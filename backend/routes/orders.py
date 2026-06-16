"""
Order CRUD routes for the E-Commerce Demo API.
"""

from decimal import Decimal

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session, joinedload

from config import get_db
from models import (
    Customer,
    Order,
    OrderCreate,
    OrderItem,
    OrderResponse,
    OrderStatusUpdate,
    Product,
)

router = APIRouter(prefix="/orders", tags=["Orders"])


@router.get("/", response_model=list[OrderResponse])
def list_orders(skip: int = 0, limit: int = 20, db: Session = Depends(get_db)):
    """Return a paginated list of orders with customer name eager-loaded."""
    orders = (
        db.query(Order)
        .options(joinedload(Order.customer), joinedload(Order.items))
        .offset(skip)
        .limit(limit)
        .all()
    )
    return orders


@router.get("/{order_id}", response_model=OrderResponse)
def get_order(order_id: int, db: Session = Depends(get_db)):
    """Return a single order by ID with items and product details."""
    order = (
        db.query(Order)
        .options(
            joinedload(Order.customer),
            joinedload(Order.items).joinedload(OrderItem.product),
        )
        .filter(Order.id == order_id)
        .first()
    )
    if not order:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Order with id {order_id} not found",
        )
    return order


@router.post("/", response_model=OrderResponse, status_code=status.HTTP_201_CREATED)
def create_order(payload: OrderCreate, db: Session = Depends(get_db)):
    """
    Create a new order with nested line items.

    Looks up current product prices, computes unit_price and line_total
    for each item, and calculates total_amount for the order.
    """
    # Validate that items list is not empty
    if not payload.items:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Order must contain at least one item",
        )

    # Validate customer exists
    customer = db.query(Customer).filter(Customer.id == payload.customer_id).first()
    if not customer:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Customer with id {payload.customer_id} not found",
        )

    # Look up all required products in a single query
    product_ids = [item.product_id for item in payload.items]
    products = db.query(Product).filter(Product.id.in_(product_ids)).all()
    product_map = {p.id: p for p in products}

    # Validate that every requested product exists
    for item in payload.items:
        if item.product_id not in product_map:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Product with id {item.product_id} not found",
            )

    # Build order items with computed prices
    total_amount = Decimal("0.00")
    order_items: list[OrderItem] = []

    for item in payload.items:
        product = product_map[item.product_id]
        unit_price = Decimal(str(product.price))
        line_total = unit_price * item.quantity
        total_amount += line_total

        order_items.append(
            OrderItem(
                product_id=item.product_id,
                quantity=item.quantity,
                unit_price=unit_price,
                line_total=line_total,
            )
        )

    # Create the order with all items in a single transaction
    order = Order(
        customer_id=payload.customer_id,
        shipping_address=payload.shipping_address,
        total_amount=total_amount,
        status="pending",
        items=order_items,
    )

    db.add(order)
    db.commit()
    db.refresh(order)

    # Eager-load relationships for the response
    order = (
        db.query(Order)
        .options(
            joinedload(Order.customer),
            joinedload(Order.items).joinedload(OrderItem.product),
        )
        .filter(Order.id == order.id)
        .first()
    )

    return order


@router.put("/{order_id}", response_model=OrderResponse)
def update_order_status(
    order_id: int, payload: OrderStatusUpdate, db: Session = Depends(get_db)
):
    """Update the status of an existing order."""
    order = db.query(Order).filter(Order.id == order_id).first()
    if not order:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Order with id {order_id} not found",
        )

    order.status = payload.status
    db.commit()
    db.refresh(order)

    # Eager-load relationships for the response
    order = (
        db.query(Order)
        .options(
            joinedload(Order.customer),
            joinedload(Order.items).joinedload(OrderItem.product),
        )
        .filter(Order.id == order.id)
        .first()
    )

    return order


@router.delete("/{order_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_order(order_id: int, db: Session = Depends(get_db)):
    """Delete an order by ID. Associated items are cascade-deleted."""
    order = db.query(Order).filter(Order.id == order_id).first()
    if not order:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Order with id {order_id} not found",
        )

    db.delete(order)
    db.commit()
    return None
