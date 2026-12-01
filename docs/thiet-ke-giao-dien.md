# Thiết kế giao diện: phần mềm mượn – trả sách

Cập nhật: 2026-12-01. Bản vẽ: canvas Design "Giao diện phần mềm mượn trả sách" — https://claude.ai/artifact/EnQYFTAgn9ggVXXW9YQLAQ. CSDL và quy tắc R1–R19: xem `thiet-ke-muon-tra-rut-gon.md`.

## 1. Phạm vi

6 màn hình nghiệp vụ mượn – trả: Cho mượn, Trả sách, Gia hạn, Thu tiền, Báo mất, Nhận sách đền. Không vẽ: đăng nhập, quản lý bạn đọc, danh sách quá hạn, quản lý nhân viên, chính sách và tham số (nhóm đã bỏ ngày 30/11).

## 2. Mẫu thiết kế

| Hạng mục | Lựa chọn |
|---|---|
| Phong cách | Flat Design + Accessible (gợi ý của skill ui-ux-pro-max cho phần mềm quản lý giáo dục) |
| Font | Be Vietnam Pro, dự phòng Noto Sans |
| Màu chính | Navy #1F4E99 (nút, bước, liên kết); thanh bên #16325C |
| Màu trạng thái | Hợp lệ #1C7C4A (nền nhãn #E7F6EC); lỗi, nợ #B42318 (#FDECEA); cảnh báo #9A3412 (#FFF1E2); thông tin #1F4E99 (#E8EEF8) |
| Nền, chữ | Nền #F4F5F7, thẻ trắng, viền #E2E5EA; chữ #1A1D23, chữ phụ #5B6270 |
| Hình khối | Phẳng: không bóng đổ, không gradient; bo góc 4px (ô, nút), 6px (thẻ) |
| Trợ năng | Tương phản chữ ≥ 4.5:1; nút và ô nhập cao ≥ 44px; viền focus 2px khi dùng bàn phím; mọi ô nhập có nhãn hiển thị; nút chỉ có biểu tượng có aria-label |

## 3. Khung chung

- Thanh điều hướng dọc bên trái (232px, nền navy): tên "Thư viện Học viện", 6 mục có biểu tượng, mục đang mở nền trắng; cuối thanh là tên nhân viên.
- Vùng làm việc: tiêu đề + một dòng hướng dẫn, nhãn ngày thao tác ở góc phải.
- Nội dung chia theo bước đánh số ①②③ đúng trình tự thao tác tại quầy; cột trái là ngữ cảnh (bạn đọc hoặc cuốn sách), cột phải là danh sách thao tác, thanh xác nhận ở cuối.
- Trạng thái hiển thị bằng nhãn màu (Hợp lệ, Bị chặn, Quá hạn, Mật, Hỏng…). Tiền và mã số canh thẳng hàng (tabular-nums).
- Kích thước khung: 1280 × 820 (Trả sách 1280 × 900); bố cục co giãn, xuống hàng khi màn hình hẹp.

## 4. Từng màn hình

| Màn hình | Bước | Nội dung chính | Client kiểm tra / tính |
|---|---|---|---|
| Cho mượn | ① Bạn đọc ② Sách mượn ③ Xác nhận | Quét số thẻ → thông tin, đang mượn x/20, quá hạn, nợ, nhãn điều kiện. Quét mã ĐKCB → bảng sách (mã, nhan đề, loại, hạn trả, kiểm tra). Thanh dưới: số hợp lệ / bị chặn / sau khi mượn, nút Lưu phiếu | Thẻ, quá hạn, nợ, trên giá, sách mật, hạn mức; tính hạn trả |
| Trả sách | ① Cuốn đang trả ② Đã nhận trong phiên | Quét mã ĐKCB → người mượn, hạn, số ngày trễ, phạt chia bậc. Tình trạng: Bình thường / Hỏng trang (nhập số trang, × 500đ) / Hỏng bìa. Tổng phạt + đền. Bảng các cuốn đã nhận, nút sang Thu tiền | Phạt lũy tiến; số trang hỏng 1..SoTrang; tiền đền hỏng trang |
| Gia hạn | ① Bạn đọc ② Chọn cuốn | Thông tin bạn đọc; bảng sách đang mượn với số lần đã gia hạn x/2, hạn mới; nút Gia hạn từng dòng (tắt khi đủ 2 lần hoặc quá hạn) | Thẻ, đúng người, < 2 lần, chưa quá hạn; tính hạn mới |
| Thu tiền | ① Bạn đọc ② Chọn khoản ③ Xác nhận | Tổng nợ; bảng khoản chưa nộp (phạt, đền mất, đền hỏng trang) có ô chọn; khoản đền bằng sách chỉ hiện "Chờ mang sách" | Cộng tổng các khoản chọn |
| Báo mất | ① Chọn lượt mượn ② Tiền phạt và hình thức đền | Bảng lượt đang mượn; thông tin sách (giá bìa, số trang); phạt đến ngày báo; 3 hình thức đền (5 × giá bìa / mua cuốn mới / 500đ/trang); ô nội dung kỷ luật; tổng phải nộp | Phạt đến ngày báo; tiền đền theo R9, R10; kỷ luật bắt buộc với sách mật |
| Nhận sách đền | ① Biên bản chờ sách ② Nhận sách | Bảng biên bản (mã, ngày, bạn đọc, lý do Mất sách / Hỏng bìa, mã cũ); xác nhận đúng đầu sách → hiện mã ĐKCB mới, nút in nhãn | Biên bản đang chờ sách |

## 5. Bổ sung khi làm phần mềm

Chưa vẽ; nhóm sẽ tự thêm khi lập trình:

1. **Cho mượn khi bạn đọc bị chặn** (thẻ khóa, còn nợ, giữ sách quá hạn): điều kiện vi phạm hiện màu đỏ, khóa ô quét sách và nút Lưu, ghi rõ lý do.
2. **Hộp xác nhận vượt hạn mức 20 cuốn**: nhân viên xác nhận mới cho lưu (ghi `VuotHanMuc`, người xác nhận).
3. **Lỗi máy chủ khi lưu**: ví dụ "Cuốn DK… vừa được quầy khác cho mượn, phiếu chưa được lưu" (index duy nhất / giao tác bị hủy).
4. **Trả sách – hỏng bìa**: thông báo "Phải đền bằng sách mới", ẩn ô số trang, nút "Lập biên bản đền sách".
5. **Báo mất sách mật**: ô nội dung kỷ luật bắt buộc, tiền đền tính theo trang.
6. **Thông báo thành công** sau mỗi thao tác (ví dụ "Đã lưu phiếu mượn PM-…").
7. **Trạng thái trống** khi chưa quét: chỉ ô quét và một dòng hướng dẫn.
8. Luồng bàn phím cho máy quét mã: Enter thêm cuốn, con trỏ tự quay lại ô mã ĐKCB.
9. Nút "Xác nhận trả" đổi nhãn theo tình trạng (bình thường / hỏng trang / hỏng bìa).

## 6. Dữ liệu mẫu trên bản vẽ

Họ tên, nhan đề, lớp, cấp bậc, chức vụ để dạng `[...]`. Số tiền mẫu đã khớp quy tắc: giáo trình trễ 40 ngày = 25.000đ; hỏng 12 trang = 6.000đ; mất sách giá bìa 80.000đ = 400.000đ; trễ 5 ngày loại khác = 5.000đ.
