using QuanLyThuVien.Data;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms;

public class FrmDangNhap : Form
{
    readonly TextBox txtTen = Theme.O(320), txtMatKhau = Theme.O(320);
    readonly Label lblLoi = Theme.Nhan("");

    public FrmDangNhap()
    {
        Text = "Đăng nhập – Quản lý Thư viện";
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = MinimizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Color.White;
        Font = Theme.Phong();
        AutoSize = true;
        AutoSizeMode = AutoSizeMode.GrowAndShrink;
        Padding = new Padding(36);

        txtMatKhau.PasswordChar = '•';   // dấu chấm nhỏ, thay cho ● to của UseSystemPasswordChar
        lblLoi.Visible = false;
        var btn = Theme.Nut("Đăng nhập");
        btn.AutoSize = false;
        AcceptButton = btn;

        // Một cột: tiêu đề, lỗi canh giữa; ô nhập, nút giãn đủ bề rộng cột để hai bên lề bằng nhau
        // Form AutoSize chỉ cộng Padding phải/dưới, nên tự đặt vị trí theo Padding trái/trên để bốn lề bằng nhau
        var cot = new TableLayoutPanel { AutoSize = true, ColumnCount = 1, Margin = new Padding(0), Location = new Point(Padding.Left, Padding.Top) };
        void Them(Control c, int tren, bool giuaNgang)
        {
            c.Margin = new Padding(0, tren, 0, 0);
            c.Anchor = giuaNgang ? AnchorStyles.Top : AnchorStyles.Left | AnchorStyles.Right;
            cot.Controls.Add(c);
        }
        Them(Theme.Nhan("Quản lý Thư viện", 18, FontStyle.Bold, Theme.Navy), 0, true);
        Them(Theme.Nhan("Tên đăng nhập", 10, FontStyle.Bold), 24, false);
        Them(txtTen, 4, false);
        Them(Theme.Nhan("Mật khẩu", 10, FontStyle.Bold), 14, false);
        Them(txtMatKhau, 4, false);
        lblLoi.MaximumSize = new Size(txtTen.Width, 0);   // lỗi dài thì xuống dòng, không kéo rộng form
        Them(lblLoi, 12, true);
        Them(btn, 20, false);
        Controls.Add(cot);
        btn.Click += (s, e) => DangNhap();
    }

    void DangNhap()
    {
        try
        {
            var nv = ThuVienRepo.DangNhap(txtTen.Text, txtMatKhau.Text);
            if (nv == null)
            {
                Theme.TrangThai(lblLoi, Theme.Loi, "Sai tên đăng nhập hoặc mật khẩu.");
                txtMatKhau.SelectAll();
                txtMatKhau.Focus();
                return;
            }
            Phien.MaNV = (int)nv["MaNV"];
            Phien.HoTen = (string)nv["HoTen"];
            DialogResult = DialogResult.OK;
        }
        catch (Exception ex)
        {
            Theme.TrangThai(lblLoi, Theme.Loi, ThongBao.TuLoi(ex));
        }
    }
}
