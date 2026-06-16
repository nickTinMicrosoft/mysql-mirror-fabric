import { Customer } from './customer.model';

export type OrderStatus = 'pending' | 'processing' | 'shipped' | 'delivered' | 'cancelled';

export interface OrderItem {
  id: number;
  order_id: number;
  product_id: number;
  quantity: number;
  unit_price: number;
  line_total: number;
  created_at: string;
}

export interface OrderItemCreate {
  product_id: number;
  quantity: number;
  unit_price: number;
}

export interface Order {
  id: number;
  customer_id: number;
  order_date: string;
  status: OrderStatus;
  total_amount: number;
  shipping_address?: string;
  items?: OrderItem[];
  customer?: Customer;
  created_at: string;
  updated_at: string;
}

export interface OrderCreate {
  customer_id: number;
  shipping_address?: string;
  items: OrderItemCreate[];
}
