using System.Diagnostics;
using System.Globalization;
using QuanLyThuVien.Forms;
using QuanLyThuVien.Rules;

namespace QuanLyThuVien
{
    internal static class Program
    {
        [STAThread]
        static void Main()
        {
            ApplicationConfiguration.Initialize();
            // Tiền 25.000đ, ngày dd/MM/yyyy
            CultureInfo.CurrentCulture = CultureInfo.DefaultThreadCurrentCulture = CultureInfo.GetCultureInfo("vi-VN");
            try
            {
                CauHinh.Nap();
            }
            catch (Exception ex)   // cả lỗi thiếu file .dll.config (TypeInitializationException), không chỉ lỗi SQL
            {
                MessageBox.Show("Không kết nối được CSDL QuanLyThuVien. Kiểm tra chuỗi kết nối 'ThuVien' trong App.config.\n\n" + ex.Message,
                    "Lỗi khởi động", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }
            KiemTraTinhTien();
            // Đăng xuất thì quay lại màn hình đăng nhập; đóng cửa sổ chính thì thoát
            while (true)
            {
                using (var dn = new FrmDangNhap())
                    if (dn.ShowDialog() != DialogResult.OK) return;
                using var chinh = new FrmMain();
                Application.Run(chinh);
                if (!chinh.DangXuat) return;
            }
        }

        // Tự kiểm tra phép tính tiền bằng số mẫu đã chốt; chỉ chạy ở bản Debug.
        // Số mẫu theo ThamSo/ChinhSachMuon mặc định: đổi dữ liệu đó thì sửa số ở đây.
        // Chạy bằng F5 để assert sai dừng ở debugger (Ctrl+F5 thì .NET tắt chương trình ngay).
        [Conditional("DEBUG")]
        static void KiemTraTinhTien()
        {
            var gt = CauHinh.ChinhSach["GT"];
            var khac = CauHinh.ChinhSach["KHAC"];
            var han = new DateTime(2026, 1, 1);
            Debug.Assert(TinhTien.Phat(han, han, gt) == 0, "Trả đúng hạn phải 0đ");
            Debug.Assert(TinhTien.Phat(han, han.AddDays(40), gt) == 25_000, "GT trễ 40 ngày phải 25.000đ");
            Debug.Assert(TinhTien.Phat(han, han.AddDays(5), khac) == 5_000, "Loại khác trễ 5 ngày phải 5.000đ");
            Debug.Assert(TinhTien.DenHongTrang(12, 320) == 6_000, "Hỏng 12 trang phải 6.000đ");
            Debug.Assert(TinhTien.CachDenMat(0, 450, 80_000)[0].SoTien == 400_000, "Giá bìa 80.000đ phải đền 400.000đ");
            Debug.Assert(TinhTien.CachDenMat(1, 120, null)[0].SoTien == 60_000, "Sách mật 120 trang phải 60.000đ");
        }
    }
}
