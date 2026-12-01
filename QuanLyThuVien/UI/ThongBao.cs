using Microsoft.Data.SqlClient;

namespace QuanLyThuVien.UI;

// Đổi lỗi server thành câu tiếng Việt cho nhân viên quầy
public static class ThongBao
{
    public static string TuLoi(Exception ex) => ex is SqlException s ? TuLoiSql(s) : ex.Message;

    public static string TuLoiSql(SqlException ex) => ex.Number switch
    {
        2601 or 2627 => "Cuốn sách vừa được quầy khác cho mượn. Phiếu chưa được lưu, hãy quét lại.",
        547 => "Dữ liệu vi phạm ràng buộc (khóa ngoại/CHECK): " + ex.Message,
        >= 50000 => ex.Message,          // THROW trong thủ tục, đã viết tiếng Việt
        -2 => "Hết thời gian chờ máy chủ, thử lại.",
        _ => "Lỗi máy chủ: " + ex.Message
    };
}
