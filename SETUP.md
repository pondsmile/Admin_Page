# การติดตั้งและตั้งค่าระบบ Admin Delivery App

## ขั้นตอนการติดตั้ง

### 1. ติดตั้ง Dependencies
```bash
flutter pub get
```

### 2. สร้างไฟล์ .g.dart สำหรับ Models
```bash
flutter packages pub run build_runner build
```

### 3. ตั้งค่า Supabase

#### 3.1 สร้างโปรเจค Supabase
1. ไปที่ [supabase.com](https://supabase.com)
2. สร้างโปรเจคใหม่
3. เก็บ URL และ anon key

#### 3.2 อัปเดตไฟล์ Config
แก้ไขไฟล์ `lib/config/supabase_config.dart`:
```dart
class SupabaseConfig {
  static const String url = 'YOUR_SUPABASE_URL'; // ใส่ URL ของ Supabase
  static const String anonKey = 'YOUR_SUPABASE_ANON_KEY'; // ใส่ anon key
  
  // Admin credentials
  static const String adminEmail = 'admin@deliveryapp.com';
  static const String adminPassword = 'admin123';
}
```

### 4. สร้างฐานข้อมูล

#### 4.1 ตารางหลัก
รัน SQL ต่อไปนี้ใน Supabase SQL Editor:

```sql
-- ตารางผู้ใช้
CREATE TABLE users (
  id UUID REFERENCES auth.users(id) PRIMARY KEY,
  email TEXT UNIQUE NOT NULL,
  first_name TEXT,
  last_name TEXT,
  phone_number TEXT,
  line_id TEXT,
  address TEXT,
  role TEXT NOT NULL DEFAULT 'customer',
  is_active BOOLEAN DEFAULT true,
  email_verified_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW(),
  last_login_at TIMESTAMP,
  profile_image TEXT
);

-- ตารางร้านค้า
CREATE TABLE stores (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  description TEXT,
  address TEXT NOT NULL,
  phone_number TEXT,
  line_id TEXT,
  logo_url TEXT,
  banner_url TEXT,
  category_id UUID REFERENCES store_categories(id),
  owner_id UUID REFERENCES users(id),
  is_active BOOLEAN DEFAULT true,
  is_open BOOLEAN DEFAULT true,
  is_suspended BOOLEAN DEFAULT false,
  auto_accept_orders BOOLEAN DEFAULT false,
  delivery_radius DECIMAL DEFAULT 5.0,
  minimum_order_amount DECIMAL DEFAULT 0.0,
  average_rating DECIMAL DEFAULT 0.0,
  total_reviews INTEGER DEFAULT 0,
  total_orders INTEGER DEFAULT 0,
  total_sales DECIMAL DEFAULT 0.0,
  opening_hours TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- ตารางออเดอร์
CREATE TABLE orders (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  customer_id UUID REFERENCES users(id),
  store_id UUID REFERENCES stores(id),
  rider_id UUID REFERENCES riders(id),
  status TEXT DEFAULT 'created',
  payment_status TEXT DEFAULT 'pending',
  payment_method TEXT DEFAULT 'cash',
  subtotal DECIMAL NOT NULL,
  delivery_fee DECIMAL DEFAULT 0.0,
  tax DECIMAL DEFAULT 0.0,
  discount DECIMAL DEFAULT 0.0,
  total DECIMAL NOT NULL,
  special_instructions TEXT,
  estimated_delivery_time TIMESTAMP,
  actual_delivery_time TIMESTAMP,
  is_bookmarked BOOLEAN DEFAULT false,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- ตารางไรเดอร์
CREATE TABLE riders (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES users(id),
  first_name TEXT NOT NULL,
  last_name TEXT NOT NULL,
  phone_number TEXT NOT NULL,
  line_id TEXT,
  vehicle_type TEXT NOT NULL,
  license_plate TEXT,
  vehicle_brand TEXT,
  vehicle_model TEXT,
  vehicle_color TEXT,
  license_number TEXT,
  tax_number TEXT,
  insurance_number TEXT,
  bank_account_number TEXT,
  bank_name TEXT,
  emergency_contact_name TEXT,
  emergency_contact_phone TEXT,
  is_available BOOLEAN DEFAULT true,
  is_active BOOLEAN DEFAULT true,
  documents_verified BOOLEAN DEFAULT false,
  average_rating DECIMAL DEFAULT 0.0,
  total_reviews INTEGER DEFAULT 0,
  total_deliveries INTEGER DEFAULT 0,
  total_earnings DECIMAL DEFAULT 0.0,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- ตารางการแจ้งเตือน
CREATE TABLE notifications (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES users(id),
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT NOT NULL,
  is_read BOOLEAN DEFAULT false,
  created_at TIMESTAMP DEFAULT NOW()
);
```

#### 4.2 ตาราง Logging
```sql
-- ตารางบันทึกกิจกรรม Admin
CREATE TABLE admin_activity_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  admin_id UUID REFERENCES users(id),
  action TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id TEXT,
  details JSONB,
  created_at TIMESTAMP DEFAULT NOW()
);

-- ตารางบันทึกการเข้าสู่ระบบ Admin
CREATE TABLE admin_login_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  admin_id UUID REFERENCES users(id),
  login_time TIMESTAMP DEFAULT NOW(),
  ip_address TEXT,
  user_agent TEXT
);

-- ตารางบันทึกการดูข้อมูล Admin
CREATE TABLE admin_view_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  admin_id UUID REFERENCES users(id),
  view_type TEXT NOT NULL,
  entity_id TEXT,
  viewed_at TIMESTAMP DEFAULT NOW()
);

-- ตารางบันทึกการ Export
CREATE TABLE admin_export_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  admin_id UUID REFERENCES users(id),
  export_type TEXT NOT NULL,
  file_name TEXT,
  record_count INTEGER,
  created_at TIMESTAMP DEFAULT NOW()
);

-- ตารางบันทึกการตั้งค่าระบบ
CREATE TABLE admin_system_config_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  admin_id UUID REFERENCES users(id),
  config_type TEXT NOT NULL,
  old_value JSONB,
  new_value JSONB,
  created_at TIMESTAMP DEFAULT NOW()
);
```

### 5. สร้าง Admin User

#### 5.1 สร้าง User ใน Supabase Auth
1. ไปที่ Authentication > Users ใน Supabase Dashboard
2. สร้าง user ใหม่ด้วย email: `admin@deliveryapp.com`
3. ตั้งรหัสผ่าน: `admin123`

#### 5.2 เพิ่มข้อมูลในตาราง users
```sql
INSERT INTO users (id, email, first_name, last_name, role, is_active)
VALUES (
  'USER_ID_FROM_AUTH', -- ใส่ ID ที่ได้จาก Auth
  'admin@deliveryapp.com',
  'Admin',
  'User',
  'admin',
  true
);
```

### 6. ตั้งค่า Row Level Security (RLS)

#### 6.1 เปิดใช้งาน RLS
```sql
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE riders ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
```

#### 6.2 สร้าง Policies
```sql
-- Policy สำหรับ Admin (สามารถดูข้อมูลทั้งหมดได้)
CREATE POLICY "Admin can view all data" ON users
  FOR ALL USING (auth.jwt() ->> 'role' = 'admin');

CREATE POLICY "Admin can view all stores" ON stores
  FOR ALL USING (auth.jwt() ->> 'role' = 'admin');

CREATE POLICY "Admin can view all orders" ON orders
  FOR ALL USING (auth.jwt() ->> 'role' = 'admin');

CREATE POLICY "Admin can view all riders" ON riders
  FOR ALL USING (auth.jwt() ->> 'role' = 'admin');

CREATE POLICY "Admin can view all notifications" ON notifications
  FOR ALL USING (auth.jwt() ->> 'role' = 'admin');
```

### 7. รันแอปพลิเคชัน

#### 7.1 สำหรับ Web
```bash
flutter run -d chrome
```

#### 7.2 สำหรับ Mobile
```bash
flutter run
```

## การใช้งาน

### เข้าสู่ระบบ
- Email: `admin@deliveryapp.com`
- Password: `admin123`

### ฟีเจอร์หลัก
1. **แดชบอร์ด** - ดูสถิติรวม
2. **จัดการร้านค้า** - ดู แก้ไข สถานะร้านค้า
3. **จัดการออเดอร์** - ดู แก้ไขสถานะออเดอร์
4. **จัดการไรเดอร์** - ดู แก้ไขข้อมูลไรเดอร์
5. **จัดการผู้ใช้** - ดู แก้ไขข้อมูลผู้ใช้
6. **การแจ้งเตือน** - จัดการการแจ้งเตือน
7. **ตั้งค่า** - ตั้งค่าระบบและออกจากระบบ

## การแก้ไขปัญหา

### ปัญหาที่พบบ่อย

1. **Supabase connection error**
   - ตรวจสอบ URL และ anon key ใน `supabase_config.dart`
   - ตรวจสอบการเชื่อมต่ออินเทอร์เน็ต

2. **Authentication error**
   - ตรวจสอบว่าสร้าง admin user ใน Supabase Auth แล้ว
   - ตรวจสอบข้อมูลในตาราง users

3. **Permission denied**
   - ตรวจสอบ RLS policies
   - ตรวจสอบ role ของ user

4. **Build errors**
   - รัน `flutter clean` แล้ว `flutter pub get`
   - รัน `flutter packages pub run build_runner build --delete-conflicting-outputs`

## การพัฒนาเพิ่มเติม

### เพิ่มฟีเจอร์ใหม่
1. สร้าง model ใหม่ใน `lib/models/`
2. สร้าง service ใหม่ใน `lib/services/`
3. สร้าง screen ใหม่ใน `lib/screens/`
4. อัปเดต router ใน `lib/services/router.dart`

### การ Deploy
1. Build สำหรับ production: `flutter build web`
2. Deploy ไปยัง hosting service ที่ต้องการ

## การสนับสนุน

หากมีปัญหาหรือคำถาม สามารถติดต่อทีมพัฒนาได้ผ่าน:
- Email: support@deliveryapp.com
- Line: @deliveryapp-support
