using QuanLyThuVien.Forms.Screens;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms;

// Khung chính: thanh điều hướng trái, mỗi màn hình là một UserControl nạp vào vùng nội dung
public class FrmMain : Form
{
    readonly Panel pnlContent = new() { Dock = DockStyle.Fill };
    readonly List<Button> nuts = new();

    public FrmMain()
    {
        Text = "Thư viện Học viện – Mượn trả sách";
        ClientSize = new Size(1280, 820);
        MinimumSize = new Size(1100, 720);
        StartPosition = FormStartPosition.CenterScreen;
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
        var ten = Theme.Nhan("Thư viện Học viện", 14, FontStyle.Bold, Color.White);
        ten.Margin = new Padding(8, 0, 0, 24);
        menu.Controls.Add(ten);
        foreach (var m in muc)
        {
            var b = new Button
            {
                Text = m.Ten, Width = 208, Height = 44, FlatStyle = FlatStyle.Flat, Font = Theme.Phong(11),
                TextAlign = ContentAlignment.MiddleLeft, Padding = new Padding(12, 0, 0, 0), Margin = new Padding(0, 0, 0, 4),
                ForeColor = Color.White, BackColor = Theme.NavyToi, Cursor = Cursors.Hand, UseVisualStyleBackColor = false
            };
            b.FlatAppearance.BorderSize = 0;
            b.Click += (s, e) => Mo(m.Tao(), b);
            nuts.Add(b);
            menu.Controls.Add(b);
        }

        var nv = Theme.Nhan("Nhân viên: " + Phien.HoTen, 10, FontStyle.Regular, Color.White);
        nv.Dock = DockStyle.Bottom;
        nv.Padding = new Padding(20, 0, 0, 16);

        var nav = new Panel { Dock = DockStyle.Left, Width = 232, BackColor = Theme.NavyToi };
        nav.Controls.Add(menu);   // Fill thêm trước để Bottom được xếp trước
        nav.Controls.Add(nv);

        Controls.Add(pnlContent);
        Controls.Add(nav);
        Shown += (s, e) => nuts[0].PerformClick();
    }

    void Mo(ManHinh uc, Button nut)
    {
        foreach (var b in nuts) { b.BackColor = Theme.NavyToi; b.ForeColor = Color.White; }
        nut.BackColor = Color.White;
        nut.ForeColor = Theme.Navy;

        foreach (Control c in pnlContent.Controls) c.Dispose();
        pnlContent.Controls.Clear();
        pnlContent.Controls.Add(uc);
    }

    // Từ Trả sách sang Thu tiền với bạn đọc vừa trả
    public void MoThuTien(string soThe)
    {
        var uc = new UcThuTien();
        Mo(uc, nuts[3]);
        uc.MoVoiThe(soThe);
    }
}
