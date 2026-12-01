# Hướng dẫn cài đặt phần mềm mượn – trả sách bằng WinForms

Dec 1, 2026 · @bbrrr

## Tổng quan

Phần mềm gồm hai phần: CSDL rút gọn 11 bảng trên SQL Server và ứng dụng WinForms 6 màn hình (Cho mượn, Trả sách, Gia hạn, Thu tiền, Báo mất, Nhận sách đền). Thiết kế gốc: `thiet-ke-muon-tra-rut-gon.md` (CSDL, R1–R19) và `thiet-ke-giao-dien.md` (giao diện).

Nguyên tắc chia việc theo yêu cầu của giảng viên: **client kiểm tra quy tắc nghiệp vụ và tính tiền trước**, server chỉ giữ toàn vẹn (khóa, CHECK, index chống mượn trùng, sinh mã ĐKCB, giao tác).

**Công nghệ đề xuất** (nhóm đổi được):

| Hạng mục | Chọn | Ghi chú |
| --- | --- | --- |
| Ngôn ngữ | C# | VB.NET cũng được, cấu trúc giữ nguyên |
| Nền tảng | .NET 10 (LTS), Windows Forms | Máy cũ chỉ có .NET Framework 4.8 thì chọn mẫu "Windows Forms App (.NET Framework)" |
| Truy cập CSDL | ADO.NET, gói `Microsoft.Data.SqlClient` | Không dùng Entity Framework cho gọn, dễ giải thích |
| CSDL | SQL Server 2017+ (Express hoặc Developer) | Như script cũ |
| Gọi server | Thủ tục lưu trữ (`sp_...`) | Mỗi thủ tục là một giao tác |

**Thứ tự làm:**

1. Cài công cụ.
2. Tạo CSDL từ script `QuanLyThuVien.sql` (gửi kèm) và nạp dữ liệu mẫu.
3. Tạo solution, chuỗi kết nối.
4. Viết lớp truy cập dữ liệu.
5. Viết lớp quy tắc ở client.
6. Viết lớp gọi thủ tục, bắt lỗi server.
7. Dựng khung giao diện và từng màn hình.
8. Chạy thử theo kịch bản, đóng gói.

## Bước 1. Cài công cụ

Cần 4 thứ, tất cả miễn phí, cài trên Windows 10/11.

| Công cụ | Chọn khi cài | Kiểm tra sau khi cài |
| --- | --- | --- |
| Visual Studio 2026 Community | Workload **.NET desktop development** | Mở VS, File → New → Project, thấy mẫu "Windows Forms App" |
| SQL Server 2022 Express (hoặc Developer) | Kiểu Basic; ghi lại tên instance (thường `localhost\SQLEXPRESS`) | Mở Services, thấy `SQL Server (SQLEXPRESS)` đang Running |
| SQL Server Management Studio (SSMS) | Mặc định | Kết nối được bằng Windows Authentication |
| Font Be Vietnam Pro | Tải từ Google Fonts, cài các file `.ttf` (Regular, Medium, SemiBold) | Font hiện trong ô chọn font của VS |

Lưu ý:

- Máy không có mạng: xin bộ cài offline của VS (layout) và SQL Server từ máy khác, chép qua USB.
- Nếu mỗi thành viên dùng máy riêng, thống nhất **cùng tên CSDL** `QuanLyThuVien` để chuỗi kết nối chỉ khác tên server.
- Font chưa cài trên máy chạy thử thì WinForms tự thay bằng font mặc định; không lỗi, chỉ khác hình.

## Bước 2. Tạo CSDL

Chạy file `QuanLyThuVien.sql` (gửi kèm trong chat) một lần là có đủ 11 bảng, view, thủ tục, phân quyền và dữ liệu mẫu. Script đã chạy thử trọn vẹn trên SQL Server Express (01/12/2026); nếu báo lỗi, gửi lại thông báo lỗi và số dòng.

1. Mở SSMS, kết nối `localhost\SQLEXPRESS` bằng Windows Authentication.
2. File → Open → File… → chọn `QuanLyThuVien.sql`.
3. Nhấn **F5**. Script tự xóa CSDL cũ cùng tên rồi tạo lại.
4. Cuối kết quả phải thấy: BanSach 13, BanDoc 5, DangMuon 2, QuaHan 1.

Script gồm:

| Phần | Nội dung | Ai dùng |
| --- | --- | --- |
| Bảng | 11 bảng, đủ CHECK, khóa, index duy nhất `UX_CTM_MotLuotMo` chống mượn trùng | Server |
| `seq_MaDKCB`, trigger cấm xóa `BanSach` | Sinh mã sách đền; giữ R2 | Server |
| `v_BanSachChiTiet` | Một cuốn: trạng thái, loại, chính sách theo loại, độ mật, số trang, giá bìa | Quét mã ĐKCB |
| `v_SachDangMuon` | Lượt đang mở + số lần đã gia hạn | Cho mượn, Gia hạn, Trả, Báo mất |
| `v_QuaHan` | Lượt đang mở đã quá hạn | Kiểm tra R12 |
| `v_KhoanNo`, `v_BanDocConNo` | Từng khoản nợ (PHAT, DEN, CHO\_SACH) và tổng theo bạn đọc | Kiểm tra R13, Thu tiền |
| `v_BienBanChoSach` | Biên bản chờ mang sách đền | Nhận sách đền |
| `sp_MuonSach`, `sp_GiaHan`, `sp_TraSach`, `sp_BaoMat`, `sp_NopTien`, `sp_NhanSachDen`, `sp_DangNhap` | Ghi dữ liệu trong một giao tác | Lưu |
| Role `r_LuuThong`, `r_QuanTri` | Quyền tối thiểu | Demo phân quyền |

Dữ liệu mẫu để thử: Học viên B (`HV2024002`) đang giữ giáo trình `DK00000004` quá hạn 40 ngày → bị chặn mượn, trả hôm nay phạt 25.000đ. Học viên C (`HV2024003`) thẻ khóa. Sách mật: `DK00000009`, `DK00000010`. Tài khoản nhân viên: `luuthong1` / `123456`.

Ngày quá hạn trong dữ liệu mẫu tính theo ngày chạy script, nên chạy lại script trước buổi demo.

**File gộp (khuyên dùng):** `QuanLyThuVien.sql` tạo CSDL tên `QuanLyThuVien`, gồm cả cấu trúc và dữ liệu mở rộng: 150 đầu sách, 758 bản sách, 95 bạn đọc, 276 phiếu mượn, đủ các tình huống quá hạn, gia hạn, hỏng, mất, nợ. Chạy một file này thay cho hai file riêng. Bạn đọc để thử: `CB0101` đang mượn đúng 20 cuốn, `CB0102` đã vượt hạn mức (23 cuốn), `HV2023114` thẻ khóa.

## Bước 3. Tạo solution và chuỗi kết nối

Một project WinForms, chia thư mục theo lớp: giao diện chỉ gọi lớp nghiệp vụ, lớp nghiệp vụ gọi lớp dữ liệu.

1. VS → Create a new project → **Windows Forms App** (C#) → tên `QuanLyThuVien`, Framework **.NET 10.0**.
2. Chuột phải project → Manage NuGet Packages → cài `Microsoft.Data.SqlClient` và `System.Configuration.ConfigurationManager`.
3. Tạo các thư mục như cây dưới.
4. Add → New Item → Application Configuration File → `App.config`, dán chuỗi kết nối bên dưới.

```
QuanLyThuVien/
  Program.cs
  App.config
  Models/        BanDoc.cs, SachDangMuon.cs, CuonSach.cs, KhoanNo.cs, ChinhSach.cs
  Data/          Db.cs, ThuVienRepo.cs          (đọc view, gọi sp)
  Rules/         QuyTac.cs, TinhTien.cs          (kiểm tra và tính ở client)
  Forms/         FrmMain.cs, FrmDangNhap.cs (tuỳ chọn)
  Forms/Screens/ UcChoMuon.cs, UcTraSach.cs, UcGiaHan.cs,
                 UcThuTien.cs, UcBaoMat.cs, UcNhanSachDen.cs
  UI/            Theme.cs, NhanTrangThai.cs      (màu, font, nhãn màu)
```

`App.config`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <connectionStrings>
    <add name="ThuVien"
         connectionString="Server=localhost\SQLEXPRESS;Database=QuanLyThuVien;Integrated Security=True;TrustServerCertificate=True" />
  </connectionStrings>
</configuration>
```

- `TrustServerCertificate=True` bắt buộc với `Microsoft.Data.SqlClient` bản mới khi SQL Server dùng chứng chỉ tự ký (máy cá nhân).
- Mỗi máy chỉ sửa `Server=`. Không đưa mật khẩu vào file khi nộp bài.

## Bước 4. Lớp truy cập dữ liệu

Một lớp `Db` mở kết nối và chạy lệnh; một lớp `ThuVienRepo` chứa mọi câu đọc view. Form không viết SQL.

`Data/Db.cs`:

```csharp
using System.Configuration;
using System.Data;
using Microsoft.Data.SqlClient;

namespace QuanLyThuVien.Data;

public static class Db
{
    static readonly string Cs =
        ConfigurationManager.ConnectionStrings["ThuVien"].ConnectionString;

    public static SqlConnection Open()
    {
        var cn = new SqlConnection(Cs);
        cn.Open();
        return cn;
    }

    // Đọc một câu SELECT có tham số thành DataTable
    public static DataTable Query(string sql, params SqlParameter[] ps)
    {
        using var cn = Open();
        using var cmd = new SqlCommand(sql, cn);
        cmd.Parameters.AddRange(ps);
        var dt = new DataTable();
        dt.Load(cmd.ExecuteReader());
        return dt;
    }

    public static SqlCommand Proc(SqlConnection cn, string name)
        => new SqlCommand(name, cn) { CommandType = CommandType.StoredProcedure };
}
```

`Data/ThuVienRepo.cs` (các hàm đọc chính):

```csharp
using System.Data;
using Microsoft.Data.SqlClient;

namespace QuanLyThuVien.Data;

public static class ThuVienRepo
{
    public static DataRow? BanDocTheoThe(string soThe)
    {
        var dt = Db.Query("SELECT * FROM BanDoc WHERE SoThe = @s", new SqlParameter("@s", soThe));
        return dt.Rows.Count == 0 ? null : dt.Rows[0];
    }

    public static DataTable SachDangMuon(int maBanDoc) => Db.Query(
        "SELECT * FROM v_SachDangMuon WHERE MaBanDoc = @m ORDER BY HanTra",
        new SqlParameter("@m", maBanDoc));

    public static DataTable KhoanNo(int maBanDoc) => Db.Query(
        "SELECT * FROM v_KhoanNo WHERE MaBanDoc = @m ORDER BY Ngay",
        new SqlParameter("@m", maBanDoc));

    public static DataRow? CuonSach(string maDKCB)
    {
        var dt = Db.Query("SELECT * FROM v_BanSachChiTiet WHERE MaDKCB = @d",
            new SqlParameter("@d", maDKCB.Trim().ToUpper()));
        return dt.Rows.Count == 0 ? null : dt.Rows[0];
    }

    public static DataRow? LuotMoTheoMa(string maDKCB)
    {
        var dt = Db.Query("SELECT * FROM v_SachDangMuon WHERE MaDKCB = @d",
            new SqlParameter("@d", maDKCB.Trim().ToUpper()));
        return dt.Rows.Count == 0 ? null : dt.Rows[0];
    }

    public static DataTable BienBanChoSach() =>
        Db.Query("SELECT * FROM v_BienBanChoSach ORDER BY NgayLap");
}
```

Chính sách mượn và tham số chỉ vài dòng, ít đổi: đọc một lần lúc mở chương trình vào lớp `CauHinh` (Bước 5), không đọc lại mỗi lần quét.

## Bước 5. Quy tắc nghiệp vụ ở client

Đây là phần giảng viên yêu cầu: mọi kiểm tra R4–R19 và mọi phép tính tiền nằm trong thư mục `Rules`, chạy trước khi bấm Lưu. Form chỉ hiển thị kết quả.

| Kiểm tra / tính | Quy tắc | Hàm | Dữ liệu cần |
| --- | --- | --- | --- |
| Thẻ hoạt động | R14, R16 | `QuyTac.KiemTraBanDoc` | `BanDoc.TrangThaiThe` |
| Không giữ sách quá hạn | R12 | `QuyTac.KiemTraBanDoc` | `v_SachDangMuon` của bạn đọc |
| Không còn nợ | R13, R17 | `QuyTac.KiemTraBanDoc` | `v_KhoanNo` của bạn đọc |
| Cuốn trên giá, không quét trùng | R2 | `QuyTac.KiemTraCuon` | `v_BanSachChiTiet` |
| Sách mật chỉ cán bộ | R4 | `QuyTac.KiemTraCuon` | `DoMat`, `LoaiBanDoc` |
| Hạn mức 20 | R7 | `QuyTac.VuotHanMuc` | số đang mượn + số quét |
| Gia hạn: < 2 lần, chưa quá hạn | R6 | `QuyTac.KiemTraGiaHan` | `SoLanGiaHan`, `HanTra` |
| Hạn trả, hạn mới | R5, R9 | `TinhTien.HanTra` | chính sách hiệu lực |
| Phạt lũy tiến | R8, R9, R11 | `TinhTien.Phat` | hạn trả, ngày trả |
| Đền mất sách | R9, R10 | `TinhTien.DenMat` | `DoMat`, `SoTrang`, `GiaBia` |
| Đền hỏng trang (1..SoTrang) | R18 | `TinhTien.DenHongTrang` | `SoTrang` |

`Rules/CauHinh.cs` — nạp chính sách và tham số một lần:

```csharp
using System.Data;
using QuanLyThuVien.Data;

namespace QuanLyThuVien.Rules;

public record ChinhSach(string Ma, int SoThang, int Nguong, int Phat1, int Phat2);

public static class CauHinh
{
    public static Dictionary<string, ChinhSach> ChinhSach = new();
    public static int HanMuc, SoLanGiaHan, DenTheoTrang, HeSoDen;

    public static void Nap()
    {
        foreach (DataRow r in Db.Query("SELECT * FROM ChinhSachMuon").Rows)
            ChinhSach[(string)r["MaChinhSach"]] = new ChinhSach((string)r["MaChinhSach"],
                Convert.ToInt32(r["SoThangMuon"]), Convert.ToInt32(r["NguongNgay"]),
                (int)r["MucPhat1"], (int)r["MucPhat2"]);

        var ts = Db.Query("SELECT MaThamSo, GiaTri FROM ThamSo").AsEnumerable()
                   .ToDictionary(r => (string)r["MaThamSo"], r => (int)r["GiaTri"]);
        HanMuc = ts["HAN_MUC_MUON"]; SoLanGiaHan = ts["SO_LAN_GIA_HAN"];
        DenTheoTrang = ts["DEN_THEO_TRANG"]; HeSoDen = ts["HE_SO_DEN"];
    }

    // R9: sách mật tính như giáo trình
    public static ChinhSach HieuLuc(string maChinhSachTheoLoai, int doMat)
        => ChinhSach[doMat > 0 ? "GT" : maChinhSachTheoLoai];
}
```

`Rules/TinhTien.cs`:

```csharp
namespace QuanLyThuVien.Rules;

public static class TinhTien
{
    public static DateTime HanTra(DateTime ngayBatDau, ChinhSach cs) => ngayBatDau.AddMonths(cs.SoThang);

    // R8: ngày 1..Nguong mức 1, từ ngày Nguong+1 mức 2
    public static int Phat(DateTime hanTra, DateTime ngay, ChinhSach cs)
    {
        int tre = (ngay.Date - hanTra.Date).Days;
        if (tre <= 0) return 0;
        int bac1 = Math.Min(tre, cs.Nguong);
        int bac2 = Math.Max(0, tre - cs.Nguong);
        return bac1 * cs.Phat1 + bac2 * cs.Phat2;   // GT trễ 40 ngày = 30×500 + 10×1000 = 25.000
    }

    // R9, R10: hình thức đền được phép và số tiền
    public static List<(string HinhThuc, int SoTien)> CachDenMat(int doMat, int soTrang, int? giaBia)
    {
        if (doMat > 0 || giaBia == null)
            return new() { ("THEO_TRANG", soTrang * CauHinh.DenTheoTrang) };
        return new() { ("GIA_BIA_X5", giaBia.Value * CauHinh.HeSoDen), ("SACH_THAY_THE", 0) };
    }

    // R18: số trang hỏng do nhân viên đếm
    public static int DenHongTrang(int soTrangHong, int soTrangSach)
    {
        if (soTrangHong < 1 || soTrangHong > soTrangSach)
            throw new ArgumentOutOfRangeException(nameof(soTrangHong), $"Số trang hỏng phải từ 1 đến {soTrangSach}.");
        return soTrangHong * CauHinh.DenTheoTrang;
    }
}
```

`Rules/QuyTac.cs` — trả về danh sách lý do bị chặn (rỗng = hợp lệ):

```csharp
using System.Data;

namespace QuanLyThuVien.Rules;

public static class QuyTac
{
    // Thứ tự đúng thiết kế: thẻ → quá hạn → nợ
    public static List<string> KiemTraBanDoc(DataRow banDoc, DataTable dangMuon, DataTable khoanNo, DateTime ngay)
    {
        var loi = new List<string>();
        if ((string)banDoc["TrangThaiThe"] == "KHOA") loi.Add("Thẻ đang bị khóa (R16).");
        int quaHan = dangMuon.AsEnumerable().Count(r => (DateTime)r["HanTra"] < ngay.Date);
        if (quaHan > 0) loi.Add($"Đang giữ {quaHan} cuốn quá hạn (R12).");
        if (khoanNo.Rows.Count > 0) loi.Add("Còn khoản phạt/đền chưa nộp hoặc chưa mang sách đền (R13).");
        return loi;
    }

    public static string? KiemTraCuon(DataRow? cuon, string loaiBanDoc, IEnumerable<string> daQuet)
    {
        if (cuon == null) return "Không có mã ĐKCB này.";
        string ma = (string)cuon["MaDKCB"];
        if (daQuet.Contains(ma)) return "Đã quét cuốn này.";
        if ((string)cuon["TrangThai"] != "TREN_GIA") return "Sách không trên giá.";
        if (Convert.ToInt32(cuon["DoMat"]) > 0 && loaiBanDoc != "CB") return "Sách mật: chỉ cán bộ được mượn (R4).";
        return null;
    }

    public static bool VuotHanMuc(int dangMuon, int soMoi) => dangMuon + soMoi > CauHinh.HanMuc;

    // R6, R16. Còn nợ vẫn được gia hạn (R13).
    public static string? KiemTraGiaHan(DataRow banDoc, DataRow luot, DateTime ngay)
    {
        if ((string)banDoc["TrangThaiThe"] == "KHOA") return "Thẻ khóa.";
        if ((int)luot["MaBanDoc"] != (int)banDoc["MaBanDoc"]) return "Không phải người đang mượn.";
        if ((int)luot["SoLanGiaHan"] >= CauHinh.SoLanGiaHan) return "Đã gia hạn đủ 2 lần.";
        if ((DateTime)luot["HanTra"] < ngay.Date) return "Đã quá hạn, không gia hạn.";
        return null;
    }
}
```

Gọi `CauHinh.Nap()` trong `Program.cs` trước `Application.Run(new FrmMain())`, rồi tự kiểm tra các phép tính bằng `Debug.Assert` với số mẫu đã chốt (GT trễ 40 ngày = 25.000đ, loại khác trễ 5 ngày = 5.000đ, hỏng 12 trang = 6.000đ, giá bìa 80.000đ → 400.000đ). Xem `QuanLyThuVien/Program.cs`; các assert chỉ chạy ở bản Debug.

## Bước 6. Gọi thủ tục server và bắt lỗi

Mọi thao tác ghi đi qua một thủ tục, mỗi thủ tục là một giao tác. Client đã kiểm tra, nhưng hai quầy có thể thao tác cùng lúc, nên vẫn phải bắt lỗi server và báo rõ cho nhân viên.

**Ngày thao tác:** lấy `DateTime.Today` **một lần** khi bấm Lưu, dùng ngày đó để tính hạn trả, tiền phạt, rồi truyền đúng ngày đó vào tham số `@Ngay`. Không truyền thì thủ tục lấy `GETDATE()` của server: máy quầy lệch giờ hoặc bấm lúc nửa đêm sẽ ghi `NgayTra` khác ngày đã dùng để tính phạt.

Ví dụ lưu phiếu mượn, truyền danh sách sách bằng tham số bảng `tt_SachMuon` (thêm vào `ThuVienRepo`):

```csharp
public static int LuuPhieuMuon(int maBanDoc, int maNV, IEnumerable<(string MaDKCB, DateTime HanTra)> ds,
                               bool vuotHanMuc, int? maNVXacNhan, DateTime ngay)
{
    var tvp = new DataTable();
    tvp.Columns.Add("MaDKCB", typeof(string));
    tvp.Columns.Add("HanTra", typeof(DateTime));
    foreach (var s in ds) tvp.Rows.Add(s.MaDKCB, s.HanTra.Date);

    using var cn = Db.Open();
    using var cmd = Db.Proc(cn, "sp_MuonSach");
    cmd.Parameters.AddWithValue("@MaBanDoc", maBanDoc);
    cmd.Parameters.AddWithValue("@MaNVLap", maNV);
    var p = cmd.Parameters.AddWithValue("@DanhSach", tvp);
    p.SqlDbType = SqlDbType.Structured; p.TypeName = "dbo.tt_SachMuon";
    cmd.Parameters.AddWithValue("@VuotHanMuc", vuotHanMuc);
    cmd.Parameters.AddWithValue("@MaNVXacNhanVuot", (object?)maNVXacNhan ?? DBNull.Value);
    cmd.Parameters.AddWithValue("@Ngay", ngay.Date);   // cùng ngày đã dùng để tính hạn trả
    var outId = cmd.Parameters.Add("@MaPhieuMuon", SqlDbType.Int);
    outId.Direction = ParameterDirection.Output;
    cmd.ExecuteNonQuery();
    return (int)outId.Value;
}
```

Các thủ tục còn lại gọi cùng kiểu:

| Màn hình | Thủ tục | Tham số client truyền |
| --- | --- | --- |
| Gia hạn | `sp_GiaHan` | MaPhieuMuon, MaDKCB, HanMoi, MaNV, Ngay |
| Trả sách | `sp_TraSach` | MaDKCB, TinhTrang, TienPhat, SoTrangHong, SoTienDen, MaNV, Ngay |
| Thu tiền | `sp_NopTien` | bảng `tt_KhoanNop` (LoaiKhoan PHAT/DEN + khóa), MaNV, Ngay |
| Báo mất | `sp_BaoMat` | MaPhieuMuon, MaDKCB, TienPhat, HinhThucDen, SoTienDen, NoiDungKyLuat, MaNV, Ngay |
| Nhận sách đền | `sp_NhanSachDen` | MaBienBan, MaNV, Ngay; nhận về `@MaDKCBMoi` |

Bắt lỗi tập trung trong `UI/ThongBao.cs`, form nào cũng dùng:

```csharp
using Microsoft.Data.SqlClient;

public static class ThongBao
{
    public static string TuLoiSql(SqlException ex) => ex.Number switch
    {
        2601 or 2627 => "Cuốn sách vừa được quầy khác cho mượn. Phiếu chưa được lưu, hãy quét lại.",
        547          => "Dữ liệu vi phạm ràng buộc (khóa ngoại/CHECK): " + ex.Message,
        >= 50000     => ex.Message,          // lỗi THROW trong thủ tục, đã viết tiếng Việt
        -2           => "Hết thời gian chờ máy chủ, thử lại.",
        _            => "Lỗi máy chủ: " + ex.Message
    };
}
```

Trong form: `try { ... } catch (SqlException ex) { MessageBox.Show(ThongBao.TuLoiSql(ex), "Không lưu được", MessageBoxButtons.OK, MessageBoxIcon.Error); }`. Lỗi xong thì nạp lại dữ liệu bạn đọc để màn hình khớp CSDL.

## Bước 7. Giao diện theo bản vẽ

Một form chính `FrmMain` có thanh điều hướng trái và vùng làm việc; mỗi màn hình là một **UserControl** nạp vào vùng làm việc. Bản vẽ tham chiếu: [Giao diện phần mềm mượn trả sách](https://claude.ai/artifact/EnQYFTAgn9ggVXXW9YQLAQ).

### 7.1 Khung chung

1. `FrmMain`: Size 1280 × 820, `StartPosition = CenterScreen`, `Font = Be Vietnam Pro 10pt`, `BackColor = #F4F5F7`.
2. Kéo `Panel pnlNav`: `Dock = Left`, `Width = 232`, `BackColor = #16325C`. Trên cùng một `Label` "Thư viện Học viện" chữ trắng; dưới cùng `Label` tên nhân viên.
3. Thêm 6 `Button` trong `pnlNav`: `FlatStyle = Flat`, `FlatAppearance.BorderSize = 0`, `Height = 44`, chữ trắng, `TextAlign = MiddleLeft`.
4. Kéo `Panel pnlContent`: `Dock = Fill`, `Padding = 24`.
5. Bấm nút nào thì tô nền trắng chữ navy cho nút đó và nạp UserControl tương ứng.

```csharp
void MoManHinh(UserControl uc, Button nut)
{
    foreach (Button b in pnlNav.Controls.OfType<Button>())
    { b.BackColor = Theme.NavyToi; b.ForeColor = Color.White; }
    nut.BackColor = Color.White; nut.ForeColor = Theme.Navy;

    pnlContent.Controls.Clear();
    uc.Dock = DockStyle.Fill;
    pnlContent.Controls.Add(uc);
}
// btnChoMuon.Click += (s, e) => MoManHinh(new UcChoMuon(NhanVienHienTai), btnChoMuon);
```

`UI/Theme.cs` giữ màu của bản thiết kế:

```csharp
public static class Theme
{
    public static readonly Color Navy = ColorTranslator.FromHtml("#1F4E99");
    public static readonly Color NavyToi = ColorTranslator.FromHtml("#16325C");
    public static readonly Color Nen = ColorTranslator.FromHtml("#F4F5F7");
    public static readonly Color Vien = ColorTranslator.FromHtml("#E2E5EA");
    public static readonly Color Chu = ColorTranslator.FromHtml("#1A1D23");
    public static readonly Color ChuPhu = ColorTranslator.FromHtml("#5B6270");
    public static readonly (Color Chu, Color Nen) HopLe = (ColorTranslator.FromHtml("#1C7C4A"), ColorTranslator.FromHtml("#E7F6EC"));
    public static readonly (Color Chu, Color Nen) Loi   = (ColorTranslator.FromHtml("#B42318"), ColorTranslator.FromHtml("#FDECEA"));
    public static readonly (Color Chu, Color Nen) CanhBao = (ColorTranslator.FromHtml("#9A3412"), ColorTranslator.FromHtml("#FFF1E2"));
    public static readonly (Color Chu, Color Nen) ThongTin = (ColorTranslator.FromHtml("#1F4E99"), ColorTranslator.FromHtml("#E8EEF8"));
}
```

Nhãn trạng thái (Hợp lệ, Bị chặn, Quá hạn, Mật…) là `Label` có `AutoSize`, `Padding = 4,2`, màu chữ/nền lấy từ `Theme`. Trong `DataGridView`, tô màu ô ở sự kiện `CellFormatting`. Tiền hiển thị `ToString("N0") + "đ"`, canh phải.

### 7.2 Từng màn hình

| UserControl | Control chính | Luồng sự kiện |
| --- | --- | --- |
| `UcChoMuon` | `txtSoThe`, nhóm thông tin bạn đọc + nhãn điều kiện, `txtMaDKCB`, `dgvSach` (Mã, Nhan đề, Loại, Hạn trả, Kiểm tra), thanh dưới (hợp lệ / bị chặn / sau khi mượn x/20), `btnLuu` | Enter ở số thẻ → `BanDocTheoThe`, `SachDangMuon`, `KhoanNo` → `KiemTraBanDoc`; có lỗi thì tô đỏ, khóa `txtMaDKCB` và `btnLuu`. Enter ở mã → `CuonSach` → `KiemTraCuon` → thêm dòng kèm `HanTra`, xóa ô mã, focus lại. Lưu: `VuotHanMuc` → hộp xác nhận → `LuuPhieuMuon` → "Đã lưu phiếu mượn PM-…" |
| `UcTraSach` | `txtMaDKCB`, thông tin lượt (người mượn, hạn, số ngày trễ, phạt chia bậc), 3 `RadioButton` tình trạng, `nudSoTrang`, tổng phạt + đền, `dgvDaNhan`, `btnXacNhan`, `btnSangThuTien` | Quét → `LuotMoTheoMa` → `Phat`. Hỏng trang: hiện `nudSoTrang` (Min 1, Max = SoTrang) → `DenHongTrang`. Hỏng bìa: ẩn số trang, hiện "Phải đền bằng sách mới", nút đổi thành "Lập biên bản đền sách". Xác nhận → `sp_TraSach`, thêm dòng vào `dgvDaNhan` |
| `UcGiaHan` | `txtSoThe`, `dgvDangMuon` (Số lần x/2, Hạn hiện tại, Hạn mới, cột nút Gia hạn) | Quét thẻ → đổ lượt đang mượn, mỗi dòng chạy `KiemTraGiaHan`; có lý do thì tắt nút dòng đó và ghi lý do. Bấm → `sp_GiaHan`, nạp lại bảng |
| `UcThuTien` | `txtSoThe`, tổng nợ, `dgvKhoan` có cột `CheckBox`, tổng đã chọn, `btnThu` | Đổ `v_KhoanNo`; dòng `CHO_SACH` hiện "Chờ mang sách", không cho chọn. Đổi ô chọn → cộng lại tổng. Thu → `sp_NopTien` |
| `UcBaoMat` | `txtSoThe`, `dgvLuot`, thông tin sách (giá bìa, số trang), phạt đến ngày báo, 3 `RadioButton` hình thức đền, `txtKyLuat`, tổng, `btnLap` | Chọn lượt → `Phat` đến hôm nay, `CachDenMat` → chỉ bật các hình thức được phép. Sách mật: `txtKyLuat` bắt buộc (trống thì không cho lập). Lập → `sp_BaoMat` |
| `UcNhanSachDen` | `dgvBienBan` (Mã, Ngày, Bạn đọc, Lý do, Mã cũ), `chkDungDauSach`, `btnNhan`, `lblMaMoi`, `btnInNhan` | Đổ `v_BienBanChoSach`. Chỉ bật `btnNhan` khi đã tick đúng đầu sách. Nhận → `sp_NhanSachDen` → hiện mã ĐKCB mới |

### 7.3 Chi tiết bắt buộc (mục 5 của thiết kế giao diện)

- Ô quét: `AcceptsReturn = false`, xử lý `KeyDown` khi `Keys.Enter`, xong thì `txtMaDKCB.Clear(); txtMaDKCB.Focus();` — máy quét mã vạch gửi Enter sau mã.
- Trạng thái trống: khi chưa quét, ẩn các nhóm thông tin, chỉ để ô quét và một dòng hướng dẫn.
- Thành công: một `Label` nền xanh trên cùng vùng làm việc, tự ẩn sau 4 giây (`System.Windows.Forms.Timer`).
- Nút và ô nhập cao tối thiểu 44px; đặt `TabIndex` theo thứ tự ①②③ để dùng bàn phím.
- Ngày thao tác lấy `DateTime.Today`; muốn demo ngày khác thì để một biến `NgayThaoTac` chung và truyền vào cả client lẫn tham số `@Ngay`.

## Bước 8. Chạy thử và đóng gói

Chạy lại script trước mỗi lượt thử để dữ liệu mẫu về đúng trạng thái ban đầu. Mỗi dòng dưới là một ca cần chụp màn hình cho báo cáo.

| # | Thao tác | Kết quả đúng | Quy tắc |
| --- | --- | --- | --- |
| 1 | Cho mượn: thẻ `HV2024001`, quét `DK00000001`, `DK00000006` | `DK00000001` hạn +6 tháng; `DK00000006` bị chặn "không trên giá" | R5, R2 |
| 2 | Cho mượn: thẻ `HV2024001`, quét `DK00000009` | Bị chặn "Sách mật" | R4 |
| 3 | Cho mượn: thẻ `CB0001`, quét `DK00000009` | Hợp lệ, hạn +6 tháng | R4, R9 |
| 4 | Cho mượn: thẻ `HV2024002` | Bị chặn "Đang giữ 1 cuốn quá hạn", ô quét khóa | R12 |
| 5 | Cho mượn: thẻ `HV2024003` | Bị chặn "Thẻ đang bị khóa" | R16 |
| 6 | Trả sách `DK00000004` bình thường | Trễ 40 ngày, phạt 25.000đ | R8 |
| 7 | Cho mượn lại: thẻ `HV2024002` | Bị chặn "Còn khoản phạt" | R13 |
| 8 | Thu tiền `HV2024002`, chọn khoản 25.000đ | Hết nợ; mượn lại được | R17 |
| 9 | Gia hạn cuốn vừa mượn ở ca 1 ba lần | Lần 3 nút bị tắt "Đã gia hạn đủ 2 lần" | R6 |
| 10 | Trả `DK00000001` hỏng 12 trang | Đền 6.000đ, sách vẫn trên giá | R18 |
| 11 | Mượn rồi trả `DK00000002` hỏng bìa, sau đó Nhận sách đền | Sách cũ `HONG`; biên bản chờ sách; nhận xong có mã ĐKCB mới (lần đầu sau khi chạy script là `DK00000863`) | R19, R15 |
| 12 | Báo mất `DK00000006` (Cán bộ D, sách giá bìa 80.000đ) | Cho chọn 5 × giá bìa = 400.000đ hoặc đền sách | R10 |
| 13 | Báo mất sách mật của ca 3, bỏ trống kỷ luật | Không cho lập; điền kỷ luật thì đền 120 × 500 = 60.000đ | R9 |
| 14 | Hai máy cùng mở Cho mượn, cùng quét `DK00000003`, lần lượt bấm Lưu | Máy sau báo "vừa được quầy khác cho mượn", phiếu không lưu | Server |

Ca 14 chứng minh phần server: có thể mở hai cửa sổ của chương trình trên cùng một máy thay cho hai máy.

**Đóng gói để chạy trên máy khác:**

1. Chuột phải project → **Publish** → Folder → Deployment mode **Self-contained**, Target runtime `win-x64`, bật **Produce single file**.
2. Chép thư mục publish cùng file `QuanLyThuVien.dll.config` (chứa chuỗi kết nối) sang máy khác.
3. Máy đích cần SQL Server và đã chạy script; sửa `Server=` trong file config cho đúng.
4. Dùng chung một SQL Server qua mạng LAN: bật TCP/IP trong SQL Server Configuration Manager. Bản Express (`SQLEXPRESS`) mặc định dùng cổng động: hoặc bật dịch vụ **SQL Server Browser** và mở UDP 1434 trên tường lửa, hoặc đặt cổng tĩnh 1433 (TCP/IP → IP Addresses → IPAll → TCP Port = 1433) rồi mở TCP 1433. Chuỗi kết nối dùng `Server=<IP máy chủ>\SQLEXPRESS`.
5. Máy quầy khác không đăng nhập được bằng Windows (`Integrated Security`) vì tài khoản Windows của nó không có trên máy chủ. Tạo một login SQL cho quầy, đồng thời để phần phân quyền có tác dụng thật:
   - SSMS → chuột phải server → Properties → Security → chọn **SQL Server and Windows Authentication mode**, khởi động lại dịch vụ SQL Server.
   - Chạy trên máy chủ (tự đặt mật khẩu, không ghi vào file nộp bài):

     ```sql
     CREATE LOGIN quay WITH PASSWORD = N'<mật khẩu>';
     USE QuanLyThuVien;
     CREATE USER quay FOR LOGIN quay;
     ALTER ROLE r_LuuThong ADD MEMBER quay;
     ```

   - Trên máy quầy, sửa `QuanLyThuVien.dll.config`: thay `Integrated Security=True` bằng `User Id=quay;Password=<mật khẩu>`.
   - Chạy lại script tạo CSDL thì phải chạy lại 3 dòng `USE`/`CREATE USER`/`ALTER ROLE` (login ở cấp server vẫn còn).
   - Kết nối bằng `quay` chỉ đọc được view và gọi được thủ tục; thử `DELETE FROM BanDoc` trong SSMS bằng login này sẽ bị từ chối — đây là phần demo phân quyền.
