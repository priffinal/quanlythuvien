# Thiết kế rút gọn: CSDL nghiệp vụ mượn – trả

Cập nhật: 2026-12-01. Dựa trên `claude/thiet-ke-csdl-thu-vien.md` (bản đầy đủ 22 bảng). Bản này chỉ giữ phần phục vụ mượn – trả. Số hiệu quy tắc R1–R19 theo báo cáo nộp giảng viên (khác số hiệu ở bản đầy đủ).

## 1. Mục đích

- Thu gọn CSDL còn các thực thể, thuộc tính cần cho nghiệp vụ mượn, gia hạn, trả, phạt, báo mất, hỏng sách, đền bù.
- Yêu cầu của giảng viên: **ưu tiên kiểm tra ràng buộc nghiệp vụ ở client** rồi mới gửi xuống server, để xử lý nhanh hơn. Ràng buộc nào đặt ở server hợp lý hơn thì giữ ở server.

**Không làm:** nhập sách, biên mục, tra cứu, thanh lý, thống kê, quản lý bạn đọc/nhân viên/tham số (giao diện).

**Thất bại nếu:** client kiểm tra đúng nhưng hai quầy vẫn cho mượn trùng một cuốn, hoặc sinh trùng mã ĐKCB. Những ràng buộc toàn vẹn kiểu này phải ở server.

## 2. Hướng đã chọn

| Hướng | Nội dung | Kết quả |
|---|---|---|
| 1. Có mất/hỏng/đền, sách đền tạo thẳng `BanSach` mới | Giữ biên bản đền bù; không qua phiếu nhập | **Chọn** – đủ nghiệp vụ, vẫn gọn |
| 2. Chỉ mượn, gia hạn, trả, phạt | Bỏ biên bản | Loại – thiếu mất/đền |

Đã cân nhắc giữ phần tra cứu (tác giả, chủ đề, NXB, số định danh) rồi bỏ theo quyết định của nhóm.

## 3. Quy tắc nghiệp vụ (R1–R19)

| # | Quy tắc |
|---|---|
| R1 | Loại tài liệu: sách, GT đại học, GT sau đại học, luận án TS, luận văn CH, đồ án |
| R2 | Mỗi cuốn một mã ĐKCB; mã không cấp lại, bản ghi không xóa |
| R3 | Bạn đọc: học viên (HV), cán bộ (CB) |
| R4 | Chỉ cán bộ được mượn sách mật |
| R5 | Hạn mượn: giáo trình 6 tháng, loại khác 1 tháng |
| R6 | Gia hạn tối đa 2 lần, chỉ người đang mượn, quá hạn thì không gia hạn |
| R7 | Hạn mức 20 cuốn; vượt cần nhân viên xác nhận |
| R8 | Phạt quá hạn lũy tiến: GT 500đ/ngày (1–30), 1.000đ (từ 31); loại khác 1.000đ / 2.000đ |
| R9 | Sách mật tính như giáo trình; mất sách mật đền 500đ/trang + kỷ luật |
| R10 | Mất sách thường: không giá bìa 500đ/trang; có giá bìa 5 × giá bìa hoặc đền sách |
| R11 | Quá hạn rồi báo mất: nộp phạt đến ngày báo mất + tiền đền |
| R12 | Đang giữ sách quá hạn thì không mượn thêm |
| R13 | Còn nợ thì không mượn mới; vẫn gia hạn, trả |
| R14 | Thẻ không thời hạn; khóa/mở thủ công |
| R15 | Đền bằng sách: cuốn đền thành bản sách mới, mã ĐKCB mới |
| R16 | Thẻ khóa: không mượn, không gia hạn; vẫn trả, báo mất |
| R17 | Còn nợ = phạt chưa nộp, tiền đền chưa nộp, hoặc phải đền sách mà chưa mang đến |
| R18 | **Trả hỏng trang:** đền số trang hỏng × 500đ; sách vẫn lên giá |
| R19 | **Trả hỏng bìa:** phải đền bằng cuốn mới cùng đầu sách (như R15); cuốn hỏng chuyển `HONG`, không cho mượn |

Phạt quá hạn (nếu có) vẫn tính riêng khi trả sách hỏng.

## 4. Lược đồ rút gọn (11 bảng)

Khóa chính **đậm**, khóa ngoại có `#`.

| # | Bảng | Thuộc tính | Thay đổi so với bản đầy đủ |
|---|---|---|---|
| 1 | ChinhSachMuon | **MaChinhSach**, TenChinhSach, SoThangMuon, NguongNgay, MucPhat1, MucPhat2 | Giữ nguyên |
| 2 | LoaiTaiLieu | **MaLoai**, TenLoai, #MaChinhSach | Giữ nguyên |
| 3 | ThamSo | **MaThamSo**, GiaTri, MoTa | Giữ nguyên (`DEN_THEO_TRANG` = 500 dùng cho cả mất sách và hỏng trang) |
| 4 | DauSach | **MaDauSach**, TieuDe, #MaLoai, SoTrang, DoMat, GiaBia | Bỏ NXB, NamXB, NgonNgu, LinhVuc, Khoa, TomTat, MaDDC, KyHieuTacGia, SoDinhDanh, người/ngày biên mục |
| 5 | BanSach | **MaDKCB**, #MaDauSach, TrangThai, GhiChu | Bỏ MaPhieuNhap, NgayThanhLy, MaNVThanhLy; TrangThai bỏ `THANH_LY` |
| 6 | BanDoc | **MaBanDoc**, LoaiBanDoc, SoThe, HoTen, NgaySinh, CapBac, ChucVu, Lop, NgayCapThe, TrangThaiThe | ChucVu bắt buộc cho cả hai loại (học viên ghi "Học viên"); Lop chỉ HV |
| 7 | NhanVien | **MaNV**, HoTen, TenDangNhap, MatKhau, VaiTro, TrangThai | Bỏ CapBac, ChucVu, SDT, NgayVaoLam; VaiTro còn `QUAN_TRI`, `LUU_THONG`; mật khẩu lưu dạng chữ thường, không băm |
| 8 | PhieuMuon | **MaPhieuMuon**, #MaBanDoc, NgayMuon, #MaNVLap, VuotHanMuc, #MaNVXacNhanVuot, GhiChu | Giữ nguyên |
| 9 | ChiTietMuon | **#MaPhieuMuon, #MaDKCB**, HanTra, NgayTra, #MaNVNhanTra, TinhTrangTra, TienPhatQuaHan, DaNopPhat, NgayNopPhat, #MaNVThuPhat | TinhTrangTra: NULL, `BINH_THUONG`, `HONG_TRANG`, `HONG_BIA`, `MAT` (thay `HONG`); thêm ngày nộp và người thu phạt để đối soát |
| 10 | GiaHan | **MaGiaHan**, #MaPhieuMuon, #MaDKCB, NgayGiaHan, HanCu, HanMoi, #MaNV | Giữ nguyên |
| 11 | BienBanDenBu | **MaBienBan**, #MaPhieuMuon, #MaDKCB, NgayLap, LoaiSuCo, SoTrangHong, HinhThucDen, SoTienDen, #MaDKCBThayThe, DaNopDen, NgayNopDen, #MaNVThuDen, NoiDungKyLuat, #MaNV | Đổi tên từ `BienBanMat`; thêm `LoaiSuCo` (`MAT`, `HONG_TRANG`, `HONG_BIA`), `SoTrangHong`, ngày nộp và người thu tiền đền |

**Bỏ hẳn:** Khoa, NguonNhap, NhaXuatBan, TacGia, ChuDe, LinhVuc, LuanVanDoAn, PhieuNhap, ChiTietNhap, DauSachTacGia, DauSachChuDe.

**Mã ĐKCB vẫn giữ** (khóa chính `BanSach`, dùng ở `ChiTietMuon`, `GiaHan`, `BienBanDenBu`). Bản sách ban đầu nạp bằng dữ liệu mẫu, định dạng `DK` + 8 chữ số.

## 5. Chia ràng buộc client / server

### Server giữ (toàn vẹn, đồng thời)

- Khóa chính, khóa ngoại, UNIQUE (`BanDoc.SoThe`, `NhanVien.TenDangNhap`, `BienBanDenBu (MaPhieuMuon, MaDKCB)`, `MaDKCBThayThe` có lọc).
- Index duy nhất có lọc `ChiTietMuon (MaDKCB) WHERE NgayTra IS NULL`: chặn hai quầy cho mượn trùng một cuốn.
- CHECK miền giá trị (LoaiBanDoc, TrangThaiThe, VaiTro, TrangThai, DoMat, TinhTrangTra, LoaiSuCo, HinhThucDen).
- CHECK giữa các cột: vượt hạn mức phải có người xác nhận; ba cột trả cùng NULL hoặc cùng có giá trị; đền bằng sách thì `SoTienDen = 0`; `LoaiSuCo = HONG_TRANG` thì `SoTrangHong > 0`, loại khác thì `SoTrangHong` NULL; `HONG_BIA` thì `HinhThucDen = SACH_THAY_THE`.
- `seq_MaDKCB`: sinh mã ĐKCB cho sách đền.
- Trigger cấm xóa `BanSach` (R2).
- Giao tác cho các thao tác ghi nhiều bảng (mục 6).
- View cho client đọc: `v_SachDangMuon`, `v_QuaHan`, `v_BanDocConNo`.

### Client kiểm tra / tính

Thẻ hoạt động, giữ sách quá hạn, còn nợ, sách trên giá, sách mật, hạn mức, số lần gia hạn, quá hạn khi gia hạn, hạn trả, tiền phạt lũy tiến, tiền đền mất sách, số trang hỏng (1 đến `DauSach.SoTrang`) và tiền đền hỏng trang.

### Bỏ ở server

`fn_TinhPhatQuaHan`, `fn_BanDocConNo`, `fn_ChinhSachHieuLuc` (client tính); `sp_TraCuuSach`, `sp_NhapSach`, `sp_ThanhLySach`; view thống kê.

## 6. Nghiệp vụ

| Nghiệp vụ | Client | Server |
|---|---|---|
| Mượn | Thẻ hoạt động (R16) → không giữ sách quá hạn (R12) → không nợ (R13) → từng cuốn `TREN_GIA` → sách mật chỉ CB (R4) → hạn mức 20 (R7). Tính `HanTra` (R5, R9) | Một giao tác: ghi `PhieuMuon`, `ChiTietMuon`; `UPDATE BanSach ... WHERE TrangThai='TREN_GIA'`, số dòng không khớp thì hủy |
| Gia hạn | Thẻ hoạt động, đúng người, < 2 lần, chưa quá hạn (R6); còn nợ vẫn được (R13). Hạn mới = hạn cũ + một chu kỳ | Một giao tác: ghi `GiaHan`, cập nhật `ChiTietMuon.HanTra` |
| Trả | Tìm lượt mở theo mã ĐKCB; tính phạt (R8). Chọn `BINH_THUONG` / `HONG_TRANG` (nhập số trang, tính × 500đ, R18) / `HONG_BIA` (bắt đền sách, R19) | Một giao tác: đóng lượt; `BanSach` → `TREN_GIA` (bình thường, hỏng trang) hoặc `HONG` (hỏng bìa); nếu hỏng thì ghi `BienBanDenBu` (`THEO_TRANG` + tiền, hoặc `SACH_THAY_THE`) |
| Nộp tiền | Hiện các khoản nợ (phạt, đền mất, đền hỏng trang) | Đặt `DaNopPhat`, `DaNopDen` kèm ngày nộp và nhân viên thu (chỉ khoản chưa nộp) |
| Báo mất | Phạt đến ngày báo (R11). Tiền đền theo R9, R10 | Một giao tác: lượt `MAT`, `BanSach` → `MAT`, ghi `BienBanDenBu` (`LoaiSuCo = MAT`) |
| Nhận sách đền | Biên bản `SACH_THAY_THE` đang chờ sách (mất hoặc hỏng bìa) | Tạo `BanSach` mới cùng đầu sách, mã từ `seq_MaDKCB`; ghi `MaDKCBThayThe` |

## 7. Quyết định nhỏ

- `ChiTietMuon.HanTra` luôn là hạn hiện hành; lịch sử ở `GiaHan`.
- Trả không bị phạt thì `DaNopPhat = 1`, `NgayNopPhat` để NULL (không có tiền thu).
- Thu tiền ghi ngày nộp và người thu (nhóm chọn ngày 01/12, để đối soát tiền mặt cuối ngày).
- Thẻ khóa: không mượn, không gia hạn; vẫn trả và báo mất.
- Hỏng trang: số trang hỏng do nhân viên đếm và nhập; sách vẫn lên giá (nhóm chọn ngày 01/12).
- Hỏng bìa và mất sách dùng chung luồng đền sách → bảng `BienBanMat` đổi tên thành `BienBanDenBu` (Claude đề xuất).

## 8. Giao diện

6 màn hình nghiệp vụ trên canvas Design "Giao diện phần mềm mượn trả sách": Cho mượn, Trả sách, Gia hạn, Thu tiền, Báo mất, Nhận sách đền. Mẫu Flat Design + Accessible; font Be Vietnam Pro; màu chính navy #1F4E99; thanh điều hướng dọc bên trái.

## 9. Để người làm tự quyết

- Thứ tự cột, kiểu dữ liệu cụ thể (giữ như script cũ nếu không có lý do đổi).
- Phân quyền: có thể giữ `r_LuuThong`, `r_QuanTri` ở mức tối thiểu.
