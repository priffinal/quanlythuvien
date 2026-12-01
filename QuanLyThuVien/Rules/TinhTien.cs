namespace QuanLyThuVien.Rules;

public static class TinhTien
{
    public static DateTime HanTra(DateTime ngayBatDau, ChinhSach cs) => ngayBatDau.AddMonths(cs.SoThang);

    // Ngày 1..Nguong mức 1, từ ngày Nguong+1 mức 2
    public static int Phat(DateTime hanTra, DateTime ngay, ChinhSach cs)
    {
        int tre = (ngay.Date - hanTra.Date).Days;
        if (tre <= 0) return 0;
        int bac1 = Math.Min(tre, cs.Nguong);
        int bac2 = Math.Max(0, tre - cs.Nguong);
        return bac1 * cs.Phat1 + bac2 * cs.Phat2;   // GT trễ 40 ngày = 30×500 + 10×1000 = 25.000
    }

    // Hình thức đền được phép và số tiền
    public static List<(string HinhThuc, int SoTien)> CachDenMat(int doMat, int soTrang, int? giaBia)
    {
        if (doMat > 0 || giaBia == null)
            return new() { ("THEO_TRANG", soTrang * CauHinh.DenTheoTrang) };
        return new() { ("GIA_BIA_X5", giaBia.Value * CauHinh.HeSoDen), ("SACH_THAY_THE", 0) };
    }

    // Số trang hỏng do nhân viên đếm
    public static int DenHongTrang(int soTrangHong, int soTrangSach)
    {
        if (soTrangHong < 1 || soTrangHong > soTrangSach)
            throw new ArgumentOutOfRangeException(nameof(soTrangHong), $"Số trang hỏng phải từ 1 đến {soTrangSach}.");
        return soTrangHong * CauHinh.DenTheoTrang;
    }
}
