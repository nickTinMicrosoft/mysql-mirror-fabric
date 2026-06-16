export interface Product {
  id: number;
  name: string;
  description?: string;
  sku: string;
  price: number;
  stock_quantity: number;
  category?: string;
  is_active: boolean;
  created_at: string;
  updated_at: string;
}

export interface ProductCreate {
  name: string;
  description?: string;
  sku: string;
  price: number;
  stock_quantity: number;
  category?: string;
  is_active: boolean;
}
