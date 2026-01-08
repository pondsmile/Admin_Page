# ระบบจัดการค่าส่ง (Delivery Fee Management)

## ภาพรวม
ระบบจัดการค่าส่งเป็นส่วนหนึ่งของ Admin Panel ที่ใช้สำหรับจัดการการตั้งค่าค่าส่งสำหรับการจัดส่งสินค้า

## คุณสมบัติ
- ✅ ดูรายการค่าส่งทั้งหมด
- ✅ แก้ไขค่าส่งที่มีอยู่
- ✅ เปิด/ปิดใช้งานค่าส่ง
- ✅ Pagination สำหรับรายการค่าส่ง

## โครงสร้างข้อมูล

### ตาราง `delivery_fee_settings`
```sql
CREATE TABLE delivery_fee_settings (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,           -- ชื่อค่าส่ง
    base_fee DECIMAL(10,2) NOT NULL,      -- ค่าส่งพื้นฐาน
    distance_fee DECIMAL(10,2) NULL,      -- ค่าส่งตามระยะทาง (บาท/กม.)
    weight_fee DECIMAL(10,2) NULL,        -- ค่าส่งตามน้ำหนัก (บาท/กก.)
    time_fee DECIMAL(10,2) NULL,          -- ค่าส่งตามเวลา (บาท/ชม.)
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

## การใช้งาน

### 1. เข้าถึงหน้าจัดการค่าส่ง
- ไปที่เมนู "จัดการค่าส่ง" ใน sidebar
- หรือไปที่ URL: `/delivery-fees`

### 2. เพิ่มค่าส่งใหม่
1. คลิกปุ่ม "เพิ่มค่าส่ง" ที่มุมขวาบน
2. กรอกข้อมูล:
   - **ชื่อค่าส่ง**: ชื่อที่อธิบายค่าส่งนี้
   - **ค่าส่งพื้นฐาน**: ค่าส่งขั้นต่ำ (บาท)
   - **ค่าส่งตามระยะทาง**: ค่าส่งต่อกิโลเมตร (ไม่บังคับ)
   - **ค่าส่งตามน้ำหนัก**: ค่าส่งต่อกิโลกรัม (ไม่บังคับ)
   - **ค่าส่งตามเวลา**: ค่าส่งต่อชั่วโมง (ไม่บังคับ)
   - **สถานะ**: เปิด/ปิดใช้งาน
3. คลิก "บันทึก"

### 3. แก้ไขค่าส่ง
1. คลิกไอคอน "แก้ไข" (ดินสอ) ในแถวของค่าส่งที่ต้องการแก้ไข
2. แก้ไขข้อมูลตามต้องการ
3. คลิก "บันทึก"

### 4. ลบค่าส่ง
1. คลิกไอคอน "ลบ" (ถังขยะ) ในแถวของค่าส่งที่ต้องการลบ
2. ยืนยันการลบใน dialog ที่ปรากฏ

### 5. เปิด/ปิดใช้งานค่าส่ง
- คลิกไอคอน toggle switch ในแถวของค่าส่งที่ต้องการเปลี่ยนสถานะ

## การคำนวณค่าส่ง

### สูตรการคำนวณ
```
ค่าส่งรวม = ค่าส่งพื้นฐาน + (ระยะทาง × ค่าส่งตามระยะทาง) + (น้ำหนัก × ค่าส่งตามน้ำหนัก) + (เวลา × ค่าส่งตามเวลา)
```

### ตัวอย่าง
- ค่าส่งพื้นฐาน: 50 บาท
- ค่าส่งตามระยะทาง: 5 บาท/กม.
- ระยะทาง: 10 กม.
- ค่าส่งรวม = 50 + (10 × 5) = 100 บาท

## ไฟล์ที่เกี่ยวข้อง

### Models
- `lib/models/delivery_fee_setting.dart` - Model สำหรับค่าส่ง

### Screens
- `lib/screens/delivery_fees/delivery_fees_screen.dart` - หน้าหลักจัดการค่าส่ง
- `lib/screens/delivery_fees/delivery_fee_create_screen.dart` - หน้าเพิ่มค่าส่ง
- `lib/screens/delivery_fees/delivery_fee_edit_screen.dart` - หน้าแก้ไขค่าส่ง

### Services
- `lib/services/supabase_service.dart` - เมธอดสำหรับจัดการข้อมูลค่าส่ง

### Routes
- `lib/constants/routes.dart` - กำหนด routes สำหรับหน้าค่าส่ง
- `lib/services/router.dart` - กำหนด navigation และ routing

### Database
- `database/create_delivery_fee_settings.sql` - SQL สำหรับสร้างตารางและข้อมูลตัวอย่าง

## การตั้งค่าฐานข้อมูล

### 1. รัน SQL Script
```bash
# รันไฟล์ SQL ใน Supabase SQL Editor
database/create_delivery_fee_settings.sql
```

### 2. ตรวจสอบ RLS Policies
ระบบใช้ Row Level Security (RLS) เพื่อความปลอดภัย:
- Admin เท่านั้นที่สามารถจัดการค่าส่งได้
- Users ทั่วไปสามารถดูค่าส่งที่เปิดใช้งานได้

## การแก้ไขปัญหา

### ปัญหาที่พบบ่อย

1. **Error: Type mismatch**
   - ตรวจสอบว่า field names ใน JSON ตรงกับ model
   - รัน `flutter packages pub run build_runner build` ใหม่

2. **ไม่สามารถเข้าถึงข้อมูลได้**
   - ตรวจสอบ RLS policies ในฐานข้อมูล
   - ตรวจสอบสิทธิ์ของผู้ใช้

3. **ข้อมูลไม่แสดง**
   - ตรวจสอบการเชื่อมต่อ Supabase
   - ตรวจสอบ console logs สำหรับ error messages

## การพัฒนาเพิ่มเติม

### คุณสมบัติที่อาจเพิ่มในอนาคต
- [ ] การตั้งค่าค่าส่งตามช่วงเวลา
- [ ] การตั้งค่าค่าส่งตามพื้นที่
- [ ] การตั้งค่าค่าส่งตามประเภทสินค้า
- [ ] การส่งออกข้อมูลเป็น Excel/CSV
- [ ] การนำเข้าข้อมูลจากไฟล์
- [ ] การประวัติการเปลี่ยนแปลงค่าส่ง
