using System.Data;

namespace QuanLyThuVien.Rules;

// Kiểm tra quy tắc nghiệp vụ ở client, trước khi gửi xuống server. Trả về lý do bị chặn (rỗng/null = hợp lệ).
public static class QuyTac
{
    // Thứ tự đúng thiết kế: thẻ → quá hạn → nợ
    public static List<string> KiemTraBanDoc(DataRow banDoc, DataTable dangMuon, DataTable khoanNo, DateTime ngay)
    {
        var loi = new List<string>();
        if ((string)banDoc["TrangThaiThe"] == "KHOA") loi.Add("Thẻ đang bị khóa.");
        int quaHan = dangMuon.AsEnumerable().Count(r => (DateTime)r["HanTra"] < ngay.Date);
        if (quaHan > 0) loi.Add($"Đang giữ {quaHan} cuốn quá hạn.");
        if (khoanNo.Rows.Count > 0) loi.Add("Còn khoản phạt/đền chưa nộp hoặc chưa mang sách đền.");
        return loi;
    }

    // Từng cuốn: có mã, chưa quét, trên giá, sách mật chỉ cán bộ
    public static string? KiemTraCuon(DataRow? cuon, string loaiBanDoc, IEnumerable<string> daQuet)
    {
        if (cuon == null) return "Không có mã ĐKCB này.";
        string ma = (string)cuon["MaDKCB"];
        if (daQuet.Contains(ma)) return "Đã quét cuốn này.";
        if ((string)cuon["TrangThai"] != "TREN_GIA") return "Sách không trên giá.";
        if (Convert.ToInt32(cuon["DoMat"]) > 0 && loaiBanDoc != "CB") return "Sách mật: chỉ cán bộ được mượn.";
        return null;
    }

    // Hạn mức số cuốn đang mượn
    public static bool VuotHanMuc(int dangMuon, int soMoi) => dangMuon + soMoi > CauHinh.HanMuc;

    // Thẻ khóa, đúng người mượn, số lần, quá hạn. Còn nợ vẫn được gia hạn.
    public static string? KiemTraGiaHan(DataRow banDoc, DataRow luot, DateTime ngay)
    {
        if ((string)banDoc["TrangThaiThe"] == "KHOA") return "Thẻ khóa.";
        if ((int)luot["MaBanDoc"] != (int)banDoc["MaBanDoc"]) return "Không phải người đang mượn.";
        if ((int)luot["SoLanGiaHan"] >= CauHinh.SoLanGiaHan) return $"Đã gia hạn đủ {CauHinh.SoLanGiaHan} lần.";
        if ((DateTime)luot["HanTra"] < ngay.Date) return "Đã quá hạn, không gia hạn.";
        return null;
    }
}
