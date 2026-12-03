namespace QuanLyThuVien.UI;

// Khung chung của một màn hình: tiêu đề, hướng dẫn, ngày thao tác, dải thông báo, phần thân
public class ManHinh : UserControl
{
    protected readonly Panel Than = new() { Dock = DockStyle.Fill, Margin = new Padding(0) };
    protected Control? ODauTien;     // ô nhận con trỏ khi mở màn hình
    readonly Label lblBao = Theme.Nhan("", 10, FontStyle.Bold);
    readonly System.Windows.Forms.Timer hen = new() { Interval = 4000 };

    public ManHinh(string tieuDe, string huongDan)
    {
        Dock = DockStyle.Fill;
        BackColor = Theme.Nen;
        Padding = new Padding(24, 20, 8, 8);
        Font = Theme.Phong();

        var dau = new TableLayoutPanel { Dock = DockStyle.Fill, AutoSize = true, ColumnCount = 2, Margin = new Padding(0, 0, 16, 8) };
        dau.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        dau.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
        dau.Controls.Add(Theme.Nhan(tieuDe, 18, FontStyle.Bold), 0, 0);
        var ngay = Theme.Nhan("", 10, FontStyle.Bold);
        Theme.TrangThai(ngay, Theme.ThongTin, "Ngày thao tác: " + Theme.Ngay(Phien.Ngay));
        dau.Controls.Add(ngay, 1, 0);
        dau.Controls.Add(Theme.Nhan(huongDan, 10, FontStyle.Regular, Theme.ChuPhu), 0, 1);

        lblBao.Margin = new Padding(0, 0, 0, 12);
        AnBao();
        Controls.Add(Theme.Doc(dau, lblBao, Than));

        hen.Tick += (s, e) => AnBao();
        Load += (s, e) => BeginInvoke(new Action(() => ODauTien?.Focus()));
    }

    // Gọi khi quay lại màn hình đã mở: giữ nội dung đã nhập, đọc lại dữ liệu có thể đã đổi ở màn khác
    public void HienLai()
    {
        ODauTien?.Focus();
        NapLai();
    }

    protected virtual void NapLai() { }

    // Thành công: nhãn xanh tự ẩn sau 4 giây
    protected void ThanhCong(string s)
    {
        Theme.TrangThai(lblBao, Theme.HopLe, "✓ " + s);
        hen.Stop();
        hen.Start();
    }

    protected void BaoLoi(string s) { hen.Stop(); Theme.TrangThai(lblBao, Theme.Loi, s); }
    protected void ThongTin(string s) { hen.Stop(); Theme.TrangThai(lblBao, Theme.ThongTin, s); }
    // Dải thông báo luôn giữ chỗ: ẩn = chữ trống cùng màu nền, để màn hình không nhảy khi nó tự ẩn
    protected void AnBao()
    {
        hen.Stop();
        Theme.TrangThai(lblBao, (Theme.Nen, Theme.Nen), " ");
    }

    // Lỗi máy chủ khi lưu: báo rõ bằng hộp thoại; nơi gọi nạp lại dữ liệu sau đó
    protected static void LoiMayChu(Exception ex) =>
        MessageBox.Show(ThongBao.TuLoi(ex), "Không lưu được", MessageBoxButtons.OK, MessageBoxIcon.Error);

    // Chạy một thao tác đọc; mất kết nối thì báo trên dải đỏ thay vì làm sập chương trình
    protected void Thu(Action a)
    {
        try { a(); }
        catch (Exception ex) { BaoLoi(ThongBao.TuLoi(ex)); }
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing) hen.Dispose();
        base.Dispose(disposing);
    }
}
