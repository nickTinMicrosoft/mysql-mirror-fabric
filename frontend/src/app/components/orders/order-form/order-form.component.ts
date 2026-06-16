import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, FormArray, Validators } from '@angular/forms';
import { Router, RouterModule } from '@angular/router';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatSelectModule } from '@angular/material/select';
import { MatButtonModule } from '@angular/material/button';
import { MatIconModule } from '@angular/material/icon';
import { MatCardModule } from '@angular/material/card';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { MatDividerModule } from '@angular/material/divider';
import { CustomerService } from '../../../services/customer.service';
import { ProductService } from '../../../services/product.service';
import { OrderService } from '../../../services/order.service';
import { Customer } from '../../../models/customer.model';
import { Product } from '../../../models/product.model';

@Component({
  selector: 'app-order-form',
  standalone: true,
  imports: [
    CommonModule, ReactiveFormsModule, RouterModule,
    MatFormFieldModule, MatInputModule, MatSelectModule,
    MatButtonModule, MatIconModule, MatCardModule,
    MatSnackBarModule, MatProgressSpinnerModule, MatDividerModule
  ],
  templateUrl: './order-form.component.html',
  styleUrl: './order-form.component.scss'
})
export class OrderFormComponent implements OnInit {
  form!: FormGroup;
  customers: Customer[] = [];
  products: Product[] = [];
  saving = false;
  loading = true;

  constructor(
    private fb: FormBuilder,
    private customerService: CustomerService,
    private productService: ProductService,
    private orderService: OrderService,
    private router: Router,
    private snackBar: MatSnackBar
  ) {}

  ngOnInit(): void {
    this.form = this.fb.group({
      customer_id: [null, Validators.required],
      shipping_address: [''],
      items: this.fb.array([])
    });

    this.loadData();
  }

  get items(): FormArray {
    return this.form.get('items') as FormArray;
  }

  loadData(): void {
    this.loading = true;
    let loaded = 0;
    const checkDone = () => {
      loaded++;
      if (loaded >= 2) {
        this.loading = false;
        this.addItem();
      }
    };

    this.customerService.getAll().subscribe({
      next: (data) => { this.customers = data; checkDone(); },
      error: () => checkDone()
    });

    this.productService.getAll(0, 1000, undefined, true).subscribe({
      next: (data) => { this.products = data; checkDone(); },
      error: () => checkDone()
    });
  }

  addItem(): void {
    const itemGroup = this.fb.group({
      product_id: [null, Validators.required],
      quantity: [1, [Validators.required, Validators.min(1)]],
      unit_price: [{ value: 0, disabled: true }],
      line_total: [{ value: 0, disabled: true }]
    });

    this.items.push(itemGroup);
  }

  removeItem(index: number): void {
    this.items.removeAt(index);
  }

  onProductChange(index: number): void {
    const item = this.items.at(index);
    const productId = item.get('product_id')?.value;
    const product = this.products.find(p => p.id === productId);

    if (product) {
      item.get('unit_price')?.setValue(product.price);
      this.updateLineTotal(index);
    }
  }

  onQuantityChange(index: number): void {
    this.updateLineTotal(index);
  }

  updateLineTotal(index: number): void {
    const item = this.items.at(index);
    const price = item.get('unit_price')?.value || 0;
    const qty = item.get('quantity')?.value || 0;
    item.get('line_total')?.setValue(price * qty);
  }

  getOrderTotal(): number {
    let total = 0;
    for (let i = 0; i < this.items.length; i++) {
      total += this.items.at(i).get('line_total')?.value || 0;
    }
    return total;
  }

  onSubmit(): void {
    if (this.form.invalid || this.items.length === 0) {
      this.form.markAllAsTouched();
      if (this.items.length === 0) {
        this.snackBar.open('Please add at least one item', 'Close', { duration: 3000 });
      }
      return;
    }

    this.saving = true;

    const formValue = this.form.getRawValue();
    const orderData = {
      customer_id: formValue.customer_id,
      shipping_address: formValue.shipping_address,
      items: formValue.items.map((item: any) => ({
        product_id: item.product_id,
        quantity: item.quantity,
        unit_price: item.unit_price
      }))
    };

    this.orderService.create(orderData).subscribe({
      next: () => {
        this.snackBar.open('Order created successfully', 'Close', { duration: 3000 });
        this.router.navigate(['/orders']);
      },
      error: () => {
        this.snackBar.open('Error creating order', 'Close', { duration: 3000 });
        this.saving = false;
      }
    });
  }
}
