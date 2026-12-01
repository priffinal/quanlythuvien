# QuanLyThuVien – phần mềm mượn – trả sách (WinForms)

Bài tập lớn môn Thực tập CSDL, học viện quân đội. Tham chiếu Libol 6.0. Viết code, chú thích, thông báo bằng tiếng Việt có dấu.

## Công nghệ (đã chốt)

- C#, .NET 10 (LTS), Windows Forms, Visual Studio 2026.
- ADO.NET với `Microsoft.Data.SqlClient`; không dùng Entity Framework.
- Chuỗi kết nối trong `App.config`, tên `ThuVien`, đọc bằng `System.Configuration.ConfigurationManager`.
- CSDL SQL Server tên `QuanLyThuVien`, tạo bằng `docs/QuanLyThuVien.sql` (cấu trúc + dữ liệu mẫu). Không sửa cấu trúc CSDL nếu chưa hỏi.

## Nguyên tắc quan trọng nhất: chia ràng buộc client / server

Yêu cầu của giảng viên: **client kiểm tra quy tắc nghiệp vụ và tính tiền trước**, rồi mới gửi xuống server.

- Client (thư mục `Rules/`): thẻ hoạt động, giữ sách quá hạn, còn nợ, sách trên giá, sách mật, hạn mức, số lần gia hạn, quá hạn khi gia hạn, hạn trả, tiền phạt lũy tiến, tiền đền mất sách, số trang hỏng và tiền đền hỏng trang.
- Server chỉ giữ toàn vẹn: khóa, CHECK, index duy nhất `UX_CTM_MotLuotMo` (chặn hai quầy mượn trùng một cuốn), `seq_MaDKCB`, trigger cấm xóa `BanSach`, giao tác trong thủ tục.
- Mọi thao tác ghi đi qua thủ tục `sp_...`. Form không viết SQL, không ghi thẳng vào bảng.
- Không đưa lại vào server các hàm đã bỏ: `fn_TinhPhatQuaHan`, `fn_BanDocConNo`, `fn_ChinhSachHieuLuc`.

## Quy tắc nghiệp vụ R1–R19

| # | Quy tắc |
|---|---|
| R1 | Loại tài liệu: SACH, GTDH, GTSDH, LATS, LVCH, DOAN |
| R2 | Mỗi cuốn một mã ĐKCB (`DK` + 8 số); mã không cấp lại, bản ghi không xóa |
| R3 | Bạn đọc: học viên HV, cán bộ CB |
| R4 | Chỉ cán bộ được mượn sách mật (`DoMat > 0`) |
| R5 | Hạn mượn: giáo trình 6 tháng, loại khác 1 tháng |
| R6 | Gia hạn tối đa 2 lần, chỉ người đang mượn, đã quá hạn thì không gia hạn; hạn mới = hạn cũ + một chu kỳ |
| R7 | Hạn mức 20 cuốn đang mượn; vượt thì nhân viên xác nhận (`VuotHanMuc`, `MaNVXacNhanVuot`) |
| R8 | Phạt lũy tiến: GT 500đ/ngày (ngày 1–30), 1.000đ (từ ngày 31); loại khác 1.000đ / 2.000đ. GT trễ 40 ngày = 25.000đ |
| R9 | Sách mật tính như giáo trình; mất sách mật đền 500đ/trang + nội dung kỷ luật bắt buộc |
| R10 | Mất sách thường: không giá bìa thì 500đ/trang; có giá bìa thì 5 × giá bìa hoặc đền sách |
| R11 | Quá hạn rồi báo mất: phạt đến ngày báo mất + tiền đền |
| R12 | Đang giữ sách quá hạn thì không mượn thêm |
| R13 | Còn nợ thì không mượn mới; vẫn gia hạn, trả |
| R14 | Thẻ không thời hạn; khóa/mở thủ công |
| R15 | Đền bằng sách: cuốn đền thành bản sách mới, mã ĐKCB mới |
| R16 | Thẻ khóa: không mượn, không gia hạn; vẫn trả, báo mất |
| R17 | Còn nợ = phạt chưa nộp, tiền đền chưa nộp, hoặc chưa mang sách đền |
| R18 | Trả hỏng trang: đền số trang hỏng × 500đ (1..SoTrang); sách vẫn lên giá |
| R19 | Trả hỏng bìa: phải đền bằng cuốn mới cùng đầu sách; cuốn hỏng chuyển `HONG` |

Thứ tự kiểm tra khi mượn: thẻ → quá hạn → nợ → từng cuốn trên giá → sách mật → hạn mức. Chính sách hiệu lực: `DoMat > 0` thì dùng `GT`, ngược lại theo `LoaiTaiLieu.MaChinhSach`. Quy định lấy từ bảng `ChinhSachMuon`, `ThamSo` (nạp một lần lúc mở chương trình), không viết cứng số.

## CSDL (11 bảng)

ChinhSachMuon, LoaiTaiLieu, ThamSo, DauSach, BanSach, BanDoc, NhanVien, PhieuMuon, ChiTietMuon, GiaHan, BienBanDenBu.

- `BanSach.TrangThai`: TREN_GIA, DANG_MUON, MAT, HONG.
- `ChiTietMuon.TinhTrangTra`: NULL (chưa trả), BINH_THUONG, HONG_TRANG, HONG_BIA, MAT. `HanTra` luôn là hạn hiện hành; lịch sử ở `GiaHan`.
- `BienBanDenBu.LoaiSuCo`: MAT, HONG_TRANG, HONG_BIA. `HinhThucDen`: THEO_TRANG, GIA_BIA_X5, SACH_THAY_THE.

View cho client đọc: `v_BanSachChiTiet`, `v_SachDangMuon` (có `SoLanGiaHan`), `v_QuaHan`, `v_KhoanNo` (LoaiKhoan PHAT / DEN / CHO_SACH), `v_BanDocConNo`, `v_BienBanChoSach`.

Thủ tục: `sp_MuonSach` (tham số bảng `tt_SachMuon`), `sp_GiaHan`, `sp_TraSach`, `sp_BaoMat`, `sp_NopTien` (tham số bảng `tt_KhoanNop`), `sp_NhanSachDen` (trả `@MaDKCBMoi`), `sp_DangNhap`. Lỗi nghiệp vụ server dùng `THROW 50xxx` với thông báo tiếng Việt; lỗi 2601/2627 = cuốn vừa được quầy khác cho mượn.

## Cấu trúc code

```
Data/    Db.cs, ThuVienRepo.cs          đọc view, gọi sp
Rules/   CauHinh.cs, QuyTac.cs, TinhTien.cs   kiểm tra và tính ở client
Forms/   FrmMain.cs; Screens/ UcChoMuon, UcTraSach, UcGiaHan, UcThuTien, UcBaoMat, UcNhanSachDen
UI/      Theme.cs, ThongBao.cs
```

`FrmMain` có thanh điều hướng trái, mỗi màn hình là một UserControl nạp vào vùng nội dung.

## Giao diện (theo bản vẽ đã chốt)

- 6 màn hình: Cho mượn, Trả sách, Gia hạn, Thu tiền, Báo mất, Nhận sách đền.
- Flat Design, font Be Vietnam Pro; màu chính navy #1F4E99, thanh bên #16325C; nền #F4F5F7, viền #E2E5EA, chữ #1A1D23, chữ phụ #5B6270.
- Màu trạng thái: hợp lệ #1C7C4A / nền #E7F6EC; lỗi, nợ #B42318 / #FDECEA; cảnh báo #9A3412 / #FFF1E2; thông tin #1F4E99 / #E8EEF8.
- Không bóng đổ, không gradient; nút và ô nhập cao tối thiểu 44px; nội dung chia bước ①②③.
- Ô quét mã: Enter thêm cuốn, con trỏ quay lại ô mã. Bạn đọc bị chặn: điều kiện vi phạm màu đỏ, khóa ô quét và nút Lưu. Vượt hạn mức: hộp xác nhận. Lỗi máy chủ khi lưu: báo rõ, nạp lại dữ liệu. Thành công: nhãn xanh tự ẩn.
- Trả sách hỏng bìa: ẩn ô số trang, nút đổi thành "Lập biên bản đền sách". Báo mất sách mật: ô kỷ luật bắt buộc.

## Dữ liệu thử

Tài khoản `luuthong1` / `123456`. Bạn đọc: `CB0101` đang mượn đúng 20 cuốn; `CB0102` đã vượt hạn mức; `HV2024002` giữ giáo trình quá hạn 40 ngày; `HV2023114` thẻ khóa; sách mật `DK00000009`.

## Khi làm việc

- Build bằng `dotnet build` sau mỗi thay đổi, sửa hết lỗi trước khi báo xong.
- Không xóa file của người dùng; không đổi tên bảng, cột, thủ tục.
- Tài liệu chi tiết trong `docs/`: `thiet-ke-muon-tra-rut-gon.md`, `thiet-ke-giao-dien.md`, `Hướng dẫn cài đặt phần mềm mượn – trả sách bằng WinForms.md`.
