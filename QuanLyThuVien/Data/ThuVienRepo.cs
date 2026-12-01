using System.Data;
using Microsoft.Data.SqlClient;

namespace QuanLyThuVien.Data;

// Tầng dữ liệu: đọc view và gọi thủ tục sp_... Không chứa quy tắc nghiệp vụ.
public static class ThuVienRepo
{
    static DataRow? Dong(DataTable dt) => dt.Rows.Count == 0 ? null : dt.Rows[0];
    static string Ma(string s) => s.Trim().ToUpperInvariant();
    static object CoHoacNull(object? v) => v ?? DBNull.Value;

    // ---------- Đọc ----------

    public static DataRow? DangNhap(string tenDangNhap, string matKhau)
    {
        using var cn = Db.Open();
        using var cmd = Db.Proc(cn, "sp_DangNhap");
        cmd.Parameters.AddWithValue("@TenDangNhap", tenDangNhap.Trim());
        cmd.Parameters.AddWithValue("@MatKhau", matKhau);
        var dt = new DataTable();
        dt.Load(cmd.ExecuteReader());
        return Dong(dt);
    }

    public static DataRow? BanDocTheoThe(string soThe) =>
        Dong(Db.Query("SELECT * FROM BanDoc WHERE SoThe = @s", new SqlParameter("@s", Ma(soThe))));

    public static DataTable SachDangMuon(int maBanDoc) => Db.Query(
        "SELECT * FROM v_SachDangMuon WHERE MaBanDoc = @m ORDER BY HanTra", new SqlParameter("@m", maBanDoc));

    public static DataTable KhoanNo(int maBanDoc) => Db.Query(
        "SELECT * FROM v_KhoanNo WHERE MaBanDoc = @m ORDER BY Ngay", new SqlParameter("@m", maBanDoc));

    public static DataRow? CuonSach(string maDKCB) =>
        Dong(Db.Query("SELECT * FROM v_BanSachChiTiet WHERE MaDKCB = @d", new SqlParameter("@d", Ma(maDKCB))));

    public static DataRow? LuotMoTheoMa(string maDKCB) =>
        Dong(Db.Query("SELECT * FROM v_SachDangMuon WHERE MaDKCB = @d", new SqlParameter("@d", Ma(maDKCB))));

    public static DataTable BienBanChoSach() => Db.Query("SELECT * FROM v_BienBanChoSach ORDER BY NgayLap");

    // ---------- Ghi: mỗi hàm một thủ tục, mỗi thủ tục một giao tác ----------
    // @Ngay luôn là ngày client đã dùng để tính hạn trả và tiền.

    static SqlParameterCollection Chay(string thuTuc, Action<SqlParameterCollection> thamSo)
    {
        using var cn = Db.Open();
        using var cmd = Db.Proc(cn, thuTuc);
        thamSo(cmd.Parameters);
        cmd.ExecuteNonQuery();
        return cmd.Parameters;
    }

    static SqlParameter Bang(string ten, string kieu, DataTable dt) =>
        new(ten, SqlDbType.Structured) { TypeName = kieu, Value = dt };

    public static int LuuPhieuMuon(int maBanDoc, int maNV, IEnumerable<(string MaDKCB, DateTime HanTra)> ds,
                                   bool vuotHanMuc, int? maNVXacNhan, DateTime ngay)
    {
        var tvp = new DataTable();
        tvp.Columns.Add("MaDKCB", typeof(string));
        tvp.Columns.Add("HanTra", typeof(DateTime));
        foreach (var s in ds) tvp.Rows.Add(s.MaDKCB, s.HanTra.Date);

        var p = Chay("sp_MuonSach", x =>
        {
            x.AddWithValue("@MaBanDoc", maBanDoc);
            x.AddWithValue("@MaNVLap", maNV);
            x.Add(Bang("@DanhSach", "dbo.tt_SachMuon", tvp));
            x.AddWithValue("@VuotHanMuc", vuotHanMuc);
            x.AddWithValue("@MaNVXacNhanVuot", CoHoacNull(maNVXacNhan));
            x.AddWithValue("@Ngay", ngay.Date);
            x.Add("@MaPhieuMuon", SqlDbType.Int).Direction = ParameterDirection.Output;
        });
        return (int)p["@MaPhieuMuon"].Value;
    }

    public static void GiaHan(int maPhieuMuon, string maDKCB, DateTime hanMoi, int maNV, DateTime ngay) =>
        Chay("sp_GiaHan", x =>
        {
            x.AddWithValue("@MaPhieuMuon", maPhieuMuon);
            x.AddWithValue("@MaDKCB", maDKCB);
            x.AddWithValue("@HanMoi", hanMoi.Date);
            x.AddWithValue("@MaNV", maNV);
            x.AddWithValue("@Ngay", ngay.Date);
        });

    public static void TraSach(string maDKCB, string tinhTrang, int tienPhat, int? soTrangHong, int soTienDen, int maNV, DateTime ngay) =>
        Chay("sp_TraSach", x =>
        {
            x.AddWithValue("@MaDKCB", maDKCB);
            x.AddWithValue("@TinhTrang", tinhTrang);
            x.AddWithValue("@TienPhat", tienPhat);
            x.AddWithValue("@SoTrangHong", CoHoacNull(soTrangHong));
            x.AddWithValue("@SoTienDen", soTienDen);
            x.AddWithValue("@MaNV", maNV);
            x.AddWithValue("@Ngay", ngay.Date);
        });

    public static void BaoMat(int maPhieuMuon, string maDKCB, int tienPhat, string hinhThucDen, int soTienDen,
                              string? noiDungKyLuat, int maNV, DateTime ngay) =>
        Chay("sp_BaoMat", x =>
        {
            x.AddWithValue("@MaPhieuMuon", maPhieuMuon);
            x.AddWithValue("@MaDKCB", maDKCB);
            x.AddWithValue("@TienPhat", tienPhat);
            x.AddWithValue("@HinhThucDen", hinhThucDen);
            x.AddWithValue("@SoTienDen", soTienDen);
            x.AddWithValue("@NoiDungKyLuat", CoHoacNull(noiDungKyLuat));
            x.AddWithValue("@MaNV", maNV);
            x.AddWithValue("@Ngay", ngay.Date);
        });

    public static void NopTien(IEnumerable<(string LoaiKhoan, int? MaPhieuMuon, string? MaDKCB, int? MaBienBan)> ds, int maNV, DateTime ngay)
    {
        var tvp = new DataTable();
        tvp.Columns.Add("LoaiKhoan", typeof(string));
        tvp.Columns.Add("MaPhieuMuon", typeof(int));
        tvp.Columns.Add("MaDKCB", typeof(string));
        tvp.Columns.Add("MaBienBan", typeof(int));
        foreach (var k in ds)
            tvp.Rows.Add(k.LoaiKhoan, CoHoacNull(k.MaPhieuMuon), CoHoacNull(k.MaDKCB), CoHoacNull(k.MaBienBan));

        Chay("sp_NopTien", x =>
        {
            x.Add(Bang("@DanhSach", "dbo.tt_KhoanNop", tvp));
            x.AddWithValue("@MaNV", maNV);
            x.AddWithValue("@Ngay", ngay.Date);
        });
    }

    public static string NhanSachDen(int maBienBan, int maNV, DateTime ngay)
    {
        var p = Chay("sp_NhanSachDen", x =>
        {
            x.AddWithValue("@MaBienBan", maBienBan);
            x.AddWithValue("@MaNV", maNV);
            x.AddWithValue("@Ngay", ngay.Date);
            x.Add("@MaDKCBMoi", SqlDbType.Char, 10).Direction = ParameterDirection.Output;
        });
        return (string)p["@MaDKCBMoi"].Value;
    }
}
