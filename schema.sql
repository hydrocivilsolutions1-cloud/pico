-- BookHive Database Schema
-- Run this in Supabase SQL Editor

-- Users table (extends auth.users)
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY REFERENCES auth.users ON DELETE CASCADE,
  email TEXT NOT NULL,
  full_name TEXT,
  avatar_url TEXT,
  role TEXT NOT NULL DEFAULT 'buyer' CHECK (role IN ('buyer', 'seller', 'admin')),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'banned')),
  created_at TIMESTAMP DEFAULT NOW()
);

-- Seller profiles table
CREATE TABLE IF NOT EXISTS seller_profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users ON DELETE CASCADE UNIQUE,
  bio TEXT,
  whatsapp TEXT,
  total_sales INTEGER DEFAULT 0,
  total_earned NUMERIC DEFAULT 0,
  commission_rate NUMERIC DEFAULT 10,
  verified BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Categories table
CREATE TABLE IF NOT EXISTS categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  slug TEXT NOT NULL UNIQUE,
  icon TEXT,
  visible BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Books table
CREATE TABLE IF NOT EXISTS books (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id UUID REFERENCES users ON DELETE CASCADE,
  title TEXT NOT NULL,
  author TEXT NOT NULL,
  isbn TEXT,
  category_id UUID REFERENCES categories ON DELETE SET NULL,
  format TEXT NOT NULL CHECK (format IN ('digital', 'physical', 'both')),
  price NUMERIC NOT NULL,
  description TEXT,
  cover_url TEXT,
  pdf_url TEXT,
  preview_url TEXT,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected', 'suspended')),
  featured BOOLEAN DEFAULT FALSE,
  bestseller BOOLEAN DEFAULT FALSE,
  total_sales INTEGER DEFAULT 0,
  average_rating NUMERIC DEFAULT 0,
  review_count INTEGER DEFAULT 0,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Orders table
CREATE TABLE IF NOT EXISTS orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  buyer_id UUID REFERENCES users ON DELETE CASCADE,
  total_amount NUMERIC NOT NULL,
  platform_fee NUMERIC NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'refunded')),
  payment_reference TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Order items table
CREATE TABLE IF NOT EXISTS order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID REFERENCES orders ON DELETE CASCADE,
  book_id UUID REFERENCES books ON DELETE CASCADE,
  seller_id UUID REFERENCES users ON DELETE CASCADE,
  price NUMERIC NOT NULL,
  commission_amount NUMERIC NOT NULL,
  format TEXT NOT NULL CHECK (format IN ('digital', 'physical', 'both'))
);

-- Reviews table
CREATE TABLE IF NOT EXISTS reviews (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  book_id UUID REFERENCES books ON DELETE CASCADE,
  user_id UUID REFERENCES users ON DELETE CASCADE,
  rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
  comment TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Wishlists table
CREATE TABLE IF NOT EXISTS wishlists (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users ON DELETE CASCADE,
  book_id UUID REFERENCES books ON DELETE CASCADE,
  created_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(user_id, book_id)
);

-- Donations table
CREATE TABLE IF NOT EXISTS donations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  donor_name TEXT,
  amount NUMERIC NOT NULL,
  message TEXT,
  anonymous BOOLEAN DEFAULT FALSE,
  payment_reference TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Withdrawals table
CREATE TABLE IF NOT EXISTS withdrawals (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id UUID REFERENCES users ON DELETE CASCADE,
  amount NUMERIC NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'paid')),
  requested_at TIMESTAMP DEFAULT NOW(),
  processed_at TIMESTAMP
);

-- Transactions table
CREATE TABLE IF NOT EXISTS transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reference TEXT NOT NULL,
  type TEXT NOT NULL CHECK (type IN ('purchase', 'donation')),
  amount NUMERIC NOT NULL,
  commission NUMERIC,
  user_id UUID REFERENCES users ON DELETE SET NULL,
  status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'completed', 'failed')),
  created_at TIMESTAMP DEFAULT NOW()
);

-- Settings table (single row)
CREATE TABLE IF NOT EXISTS settings (
  id INTEGER PRIMARY KEY DEFAULT 1,
  commission_percent NUMERIC DEFAULT 10,
  auto_approve_books BOOLEAN DEFAULT FALSE,
  seller_registration_open BOOLEAN DEFAULT TRUE,
  donations_enabled BOOLEAN DEFAULT TRUE,
  featured_slots INTEGER DEFAULT 6,
  maintenance_mode BOOLEAN DEFAULT FALSE,
  admin_whatsapp TEXT DEFAULT '+265887942211',
  paychangu_key TEXT,
  platform_name TEXT DEFAULT 'BookHive',
  platform_tagline TEXT
);

-- Enable RLS on all tables
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE seller_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE books ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE order_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE wishlists ENABLE ROW LEVEL SECURITY;
ALTER TABLE donations ENABLE ROW LEVEL SECURITY;
ALTER TABLE withdrawals ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE settings ENABLE ROW LEVEL SECURITY;

-- RLS POLICIES

-- Users table policies
CREATE POLICY "Users can read own data" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own data" ON users
  FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Admin can read all users" ON users
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Admin can update all users" ON users
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Admin can delete users" ON users
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

-- Seller profiles policies
CREATE POLICY "Public can read seller profiles" ON seller_profiles
  FOR SELECT USING (TRUE);

CREATE POLICY "Sellers can update own profile" ON seller_profiles
  FOR UPDATE USING (user_id = auth.uid());

CREATE POLICY "Admin can update all seller profiles" ON seller_profiles
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

-- Categories policies
CREATE POLICY "Public can read visible categories" ON categories
  FOR SELECT USING (visible = TRUE OR EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin'));

CREATE POLICY "Admin can manage categories" ON categories
  FOR ALL USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

-- Books policies
CREATE POLICY "Public can read approved books" ON books
  FOR SELECT USING (
    status = 'approved' OR EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role IN ('admin', 'seller'))
  );

CREATE POLICY "Sellers can insert own books" ON books
  FOR INSERT USING (seller_id = auth.uid());

CREATE POLICY "Sellers can update own books" ON books
  FOR UPDATE USING (seller_id = auth.uid());

CREATE POLICY "Admin can update all books" ON books
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Admin can delete books" ON books
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

-- Orders policies
CREATE POLICY "Buyers can read own orders" ON orders
  FOR SELECT USING (buyer_id = auth.uid());

CREATE POLICY "Buyers can insert own orders" ON orders
  FOR INSERT USING (buyer_id = auth.uid());

CREATE POLICY "Admin can read all orders" ON orders
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Admin can update orders" ON orders
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

-- Order items policies
CREATE POLICY "Buyers read own order items" ON order_items
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM orders WHERE id = order_id AND buyer_id = auth.uid())
  );

CREATE POLICY "Sellers read own order items" ON order_items
  FOR SELECT USING (seller_id = auth.uid());

CREATE POLICY "Admin can read all order items" ON order_items
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Authenticated can insert order items" ON order_items
  FOR INSERT USING (auth.uid() IS NOT NULL);

-- Reviews policies
CREATE POLICY "Public can read all reviews" ON reviews
  FOR SELECT USING (TRUE);

CREATE POLICY "Authenticated can insert reviews" ON reviews
  FOR INSERT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Admin can delete reviews" ON reviews
  FOR DELETE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

-- Wishlists policies
CREATE POLICY "Users can manage own wishlist" ON wishlists
  FOR ALL USING (user_id = auth.uid());

-- Donations policies
CREATE POLICY "Public can insert donations" ON donations
  FOR INSERT USING (TRUE);

CREATE POLICY "Admin can read donations" ON donations
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

-- Withdrawals policies
CREATE POLICY "Sellers can read own withdrawals" ON withdrawals
  FOR SELECT USING (seller_id = auth.uid());

CREATE POLICY "Sellers can insert own withdrawals" ON withdrawals
  FOR INSERT USING (seller_id = auth.uid());

CREATE POLICY "Admin can read all withdrawals" ON withdrawals
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Admin can update withdrawals" ON withdrawals
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

-- Transactions policies
CREATE POLICY "Users can read own transactions" ON transactions
  FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "Admin can read all transactions" ON transactions
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

CREATE POLICY "Authenticated can insert transactions" ON transactions
  FOR INSERT USING (auth.uid() IS NOT NULL);

-- Settings policies
CREATE POLICY "Public can read settings" ON settings
  FOR SELECT USING (TRUE);

CREATE POLICY "Admin can update settings" ON settings
  FOR UPDATE USING (
    EXISTS (SELECT 1 FROM users WHERE id = auth.uid() AND role = 'admin')
  );

-- Trigger: Create user profile on signup
CREATE OR REPLACE FUNCTION create_user_profile()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, full_name, role, status)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', ''),
    'buyer',
    'active'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION create_user_profile();

-- Insert default settings
INSERT INTO settings (id, commission_percent, auto_approve_books, seller_registration_open, donations_enabled, featured_slots, maintenance_mode, admin_whatsapp, platform_name, platform_tagline)
VALUES (1, 10, FALSE, TRUE, TRUE, 6, FALSE, '+265887942211', 'BookHive', 'Knowledge lives here')
ON CONFLICT (id) DO NOTHING;