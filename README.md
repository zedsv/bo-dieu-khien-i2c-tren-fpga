# Bộ điều khiển giao tiếp I2C trên FPGA

## 1. Giới thiệu

Dự án thiết kế bộ điều khiển giao tiếp I2C Master bằng ngôn ngữ Verilog HDL, triển khai trên bo mạch FPGA Zynq-7010 và kết nối thực tế với màn hình LCD 1602 giao tiếp I2C.

Mục tiêu là xây dựng, mô phỏng và kiểm chứng một bộ điều khiển giao tiếp ngoại vi có thể tái sử dụng trong các hệ thống FPGA.

## 2. Nền tảng phát triển

- **Ngôn ngữ thiết kế:** Verilog HDL
- **Nền tảng phần cứng:** FPGA Zynq-7010
- **Bo mạch:** ACZ702-CB
- **Thiết bị ngoại vi:** LCD 1602 giao tiếp I2C
- **Công cụ thiết kế và mô phỏng:** Xilinx Vivado

## 3. Kết quả thực hiện

- Thiết kế bộ điều khiển giao tiếp I2C bằng Verilog.
- Xây dựng testbench phục vụ mô phỏng.
- Triển khai thiết kế trên FPGA thực tế.
- Kết nối và điều khiển màn hình LCD 1602 thông qua giao tiếp I2C thành công.

## 4. Cấu trúc thư mục

```text
bo-dieu-khien-i2c-tren-fpga/
├── rtl/
│   └── I2C.v
├── sim/
│   └── tb_I2C_timing.v
└── README.md
```

## 5. Hướng phát triển

- Hoàn thiện kiểm thử các trạng thái giao tiếp I2C.
- Đánh giá tài nguyên phần cứng sử dụng trên FPGA.
- Tối ưu thiết kế và phát triển thành IP Core có khả năng tái sử dụng.
