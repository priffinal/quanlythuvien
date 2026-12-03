using QuanLyThuVien.Forms.Screens;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms;

// Khung chính: thanh điều hướng trái, mỗi màn hình là một UserControl nạp vào vùng nội dung
public class FrmMain : Form
{
    readonly Panel pnlContent = new() { Dock = DockStyle.Fill };
    readonly List<Button> nuts = new();
    readonly Func<ManHinh>[] tao;
    readonly ManHinh?[] manHinh;   // mỗi mục menu một màn hình, tạo một lần rồi giữ lại để không mất thông tin đang nhập

    // Program mở lại màn hình đăng nhập khi nhân viên bấm Đăng xuất
    public bool DangXuat { get; private set; }

    public FrmMain()
    {
        Text = "Quản lý Thư viện";
        ClientSize = new Size(1280, 820);
        MinimumSize = new Size(1100, 720);
        StartPosition = FormStartPosition.CenterScreen;
        WindowState = FormWindowState.Maximized;   // bảng nhiều cột, mở toàn màn hình để không bị cắt chữ
        BackColor = Theme.Nen;
        Font = Theme.Phong();

        (string Ten, Func<ManHinh> Tao)[] muc =
        {
            ("Cho mượn", () => new UcChoMuon()),
            ("Trả sách", () => new UcTraSach()),
            ("Gia hạn", () => new UcGiaHan()),
            ("Thu tiền", () => new UcThuTien()),
            ("Báo mất", () => new UcBaoMat()),
            ("Nhận sách đền", () => new UcNhanSachDen()),
        };

        var menu = new FlowLayoutPanel
        {
            Dock = DockStyle.Fill, FlowDirection = FlowDirection.TopDown, WrapContents = false, Padding = new Padding(12, 20, 12, 0)
        };
        var ten = Theme.Nhan("Quản lý Thư viện", 12, FontStyle.Bold, Color.White);
        ten.Margin = new Padding(8, 0, 0, 24);
        menu.Controls.Add(ten);
        tao = muc.Select(m => m.Tao).ToArray();
        manHinh = new ManHinh?[muc.Length];
        for (int i = 0; i < muc.Length; i++)
        {
            var m = muc[i];
            int so = i;
            var b = new Button
            {
                Text = m.Ten, Width = 208, Height = 44, FlatStyle = FlatStyle.Flat, Font = Theme.Phong(11),
                TextAlign = ContentAlignment.MiddleLeft, Padding = new Padding(12, 0, 0, 0), Margin = new Padding(0, 0, 0, 4),
                ForeColor = Color.White, BackColor = Theme.NavyToi, Cursor = Cursors.Hand, UseVisualStyleBackColor = false
            };
            b.FlatAppearance.BorderSize = 0;
            b.Click += (s, e) => Mo(so);
            nuts.Add(b);
            menu.Controls.Add(b);
        }

        var nv = Theme.Nhan(Phien.HoTen, 10, FontStyle.Regular, Color.White);
        var btnDangXuat = new Button
        {
            Text = "Đăng xuất", Width = 208, Height = 44, FlatStyle = FlatStyle.Flat, Font = Theme.Phong(10, FontStyle.Bold),
            ForeColor = Color.White, BackColor = Theme.NavyToi, Cursor = Cursors.Hand, UseVisualStyleBackColor = false,
            Margin = new Padding(0, 8, 0, 0)
        };
        btnDangXuat.FlatAppearance.BorderColor = ColorTranslator.FromHtml("#B8C4D9");
        btnDangXuat.Click += (s, e) => { DangXuat = true; Close(); };
        var chan = Theme.Chong(nv, btnDangXuat);
        chan.Dock = DockStyle.Bottom;
        chan.Padding = new Padding(12, 0, 12, 16);
        nv.Margin = new Padding(8, 4, 0, 4);

        var nav = new Panel { Dock = DockStyle.Left, Width = 232, BackColor = Theme.NavyToi };
        nav.Controls.Add(menu);   // Fill thêm trước để Bottom được xếp trước
        nav.Controls.Add(chan);

        Controls.Add(pnlContent);
        Controls.Add(nav);
        Shown += (s, e) => nuts[0].PerformClick();
        // Màn hình đang ẩn không nằm trong cây control nên form không tự hủy: hủy khi đóng (đăng xuất, thoát)
        FormClosed += (s, e) => { foreach (var uc in manHinh) uc?.Dispose(); };

        // F1–F6 mở 6 màn hình theo thứ tự trên thanh điều hướng
        KeyPreview = true;
        KeyDown += (s, e) =>
        {
            int i = e.KeyCode - Keys.F1;
            if (i < 0 || i >= nuts.Count) return;
            e.Handled = true;
            nuts[i].PerformClick();
        };
    }

    ManHinh Mo(int so)
    {
        foreach (var b in nuts) { b.BackColor = Theme.NavyToi; b.ForeColor = Color.White; }
        nuts[so].BackColor = Color.White;
        nuts[so].ForeColor = Theme.Navy;

        bool daCo = manHinh[so] != null;
        var uc = manHinh[so] ??= tao[so]();
        if (pnlContent.Controls.Contains(uc)) return uc;   // bấm lại mục đang mở
        pnlContent.Controls.Clear();   // chỉ gỡ ra, không Dispose: giữ nguyên nội dung đã nhập
        pnlContent.Controls.Add(uc);
        if (daCo) uc.HienLai();
        return uc;
    }

    // Từ Trả sách sang Thu tiền với bạn đọc vừa trả
    public void MoThuTien(string soThe)
    {
        var uc = (UcThuTien)Mo(3);
        uc.MoVoiThe(soThe);
    }
}
