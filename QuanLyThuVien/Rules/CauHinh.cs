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

    // Sách mật tính như giáo trình
    public static ChinhSach HieuLuc(string maChinhSachTheoLoai, int doMat)
        => ChinhSach[doMat > 0 ? "GT" : maChinhSachTheoLoai];

    // Cho một dòng của v_BanSachChiTiet / v_SachDangMuon
    public static ChinhSach HieuLuc(DataRow cuon)
        => HieuLuc((string)cuon["MaChinhSach"], Convert.ToInt32(cuon["DoMat"]));
}
