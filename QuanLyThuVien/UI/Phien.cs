namespace QuanLyThuVien.UI;

// Nhân viên đang đăng nhập và ngày thao tác
public static class Phien
{
    public static int MaNV;
    public static string HoTen = "";

    // Một ngày chung cho phép tính ở client và tham số @Ngay của thủ tục
    public static DateTime Ngay => DateTime.Today;
}
