import { Component, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ReactiveFormsModule, FormBuilder, FormGroup, Validators } from '@angular/forms';
import { ActivatedRoute, Router, RouterModule } from '@angular/router';
import { MatFormFieldModule } from '@angular/material/form-field';
import { MatInputModule } from '@angular/material/input';
import { MatButtonModule } from '@angular/material/button';
import { MatCardModule } from '@angular/material/card';
import { MatSnackBar, MatSnackBarModule } from '@angular/material/snack-bar';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { CustomerService } from '../../../services/customer.service';

@Component({
  selector: 'app-customer-form',
  standalone: true,
  imports: [
    CommonModule, ReactiveFormsModule, RouterModule,
    MatFormFieldModule, MatInputModule, MatButtonModule,
    MatCardModule, MatSnackBarModule, MatProgressSpinnerModule
  ],
  templateUrl: './customer-form.component.html',
  styleUrl: './customer-form.component.scss'
})
export class CustomerFormComponent implements OnInit {
  form!: FormGroup;
  isEdit = false;
  customerId?: number;
  loading = false;
  saving = false;

  constructor(
    private fb: FormBuilder,
    private customerService: CustomerService,
    private route: ActivatedRoute,
    private router: Router,
    private snackBar: MatSnackBar
  ) {}

  ngOnInit(): void {
    this.form = this.fb.group({
      first_name: ['', Validators.required],
      last_name: ['', Validators.required],
      email: ['', [Validators.required, Validators.email]],
      phone: [''],
      address: [''],
      city: [''],
      state: [''],
      zip_code: ['']
    });

    const id = this.route.snapshot.paramMap.get('id');
    if (id) {
      this.isEdit = true;
      this.customerId = +id;
      this.loadCustomer();
    }
  }

  loadCustomer(): void {
    this.loading = true;
    this.customerService.getById(this.customerId!).subscribe({
      next: (customer) => {
        this.form.patchValue(customer);
        this.loading = false;
      },
      error: () => {
        this.snackBar.open('Error loading customer', 'Close', { duration: 3000 });
        this.router.navigate(['/customers']);
      }
    });
  }

  onSubmit(): void {
    if (this.form.invalid) {
      this.form.markAllAsTouched();
      return;
    }

    this.saving = true;
    const data = this.form.value;

    const request = this.isEdit
      ? this.customerService.update(this.customerId!, data)
      : this.customerService.create(data);

    request.subscribe({
      next: () => {
        this.snackBar.open(
          this.isEdit ? 'Customer updated successfully' : 'Customer created successfully',
          'Close', { duration: 3000 }
        );
        this.router.navigate(['/customers']);
      },
      error: () => {
        this.snackBar.open('Error saving customer', 'Close', { duration: 3000 });
        this.saving = false;
      }
    });
  }
}
