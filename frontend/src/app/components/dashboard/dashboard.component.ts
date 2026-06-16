import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { RouterModule } from '@angular/router';
import { MatCardModule } from '@angular/material/card';
import { MatTableModule } from '@angular/material/table';
import { MatChipsModule } from '@angular/material/chips';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { CustomerService } from '../../services/customer.service';
import { ProductService } from '../../services/product.service';
import { OrderService } from '../../services/order.service';
import { Order, OrderStatus } from '../../models/order.model';

@Component({
  selector: 'app-dashboard',
  standalone: true,
  imports: [
    CommonModule, RouterModule, MatCardModule, MatTableModule,
    MatChipsModule, MatIconModule, MatProgressSpinnerModule
  ],
  templateUrl: './dashboard.component.html',
  styleUrl: './dashboard.component.scss'
})
export class DashboardComponent implements OnInit {
  totalCustomers = 0;
  totalProducts = 0;
  totalOrders = 0;
  recentOrders: Order[] = [];
  loading = true;
  displayedColumns = ['id', 'customer', 'date', 'status', 'total'];

  constructor(
    private customerService: CustomerService,
    private productService: ProductService,
    private orderService: OrderService
  ) {}

  ngOnInit(): void {
    this.loadDashboardData();
  }

  loadDashboardData(): void {
    this.loading = true;

    this.customerService.getAll(0, 1000).subscribe({
      next: (customers) => this.totalCustomers = customers.length,
      error: () => this.totalCustomers = 0
    });

    this.productService.getAll(0, 1000).subscribe({
      next: (products) => this.totalProducts = products.length,
      error: () => this.totalProducts = 0
    });

    this.orderService.getAll(0, 1000).subscribe({
      next: (orders) => {
        this.totalOrders = orders.length;
        this.recentOrders = orders
          .sort((a, b) => new Date(b.created_at).getTime() - new Date(a.created_at).getTime())
          .slice(0, 5);
        this.loading = false;
      },
      error: () => {
        this.totalOrders = 0;
        this.loading = false;
      }
    });
  }

  getStatusColor(status: OrderStatus): string {
    const colors: Record<OrderStatus, string> = {
      pending: 'warn',
      processing: 'primary',
      shipped: 'accent',
      delivered: 'primary',
      cancelled: 'warn'
    };
    return colors[status] || 'primary';
  }

  getCustomerName(order: Order): string {
    if (order.customer) {
      return `${order.customer.first_name} ${order.customer.last_name}`;
    }
    return `Customer #${order.customer_id}`;
  }
}
