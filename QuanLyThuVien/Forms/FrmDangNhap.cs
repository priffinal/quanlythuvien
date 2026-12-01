using QuanLyThuVien.Data;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms;

public class FrmDangNhap : Form
{
    readonly TextBox txtTen = Theme.O(320), txtMatKhau = Theme.O(320);
    readonly Label lblLoi = Theme.Nhan("");

    public FrmDangNhap()
    {
        Text = "Đăng nhập – Thư viện Học viện";
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = MinimizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Color.White;
        Font = Theme.Phong();
        AutoSize = true;
        AutoSizeMode = AutoSizeMode.GrowAndShrink;
        Padding = new Padding(32, 24, 32, 24);

        txtMatKhau.PasswordChar = '•';   // dấu chấm nhỏ, thay cho ● to của UseSystemPasswordChar
        lblLoi.Visible = false;
        var btn = Theme.Nut("Đăng nhập");
        AcceptButton = btn;
        Controls.Add(Theme.Chong(
            Theme.Nhan("Thư viện Học viện", 16, FontStyle.Bold, Theme.Navy),
            Theme.Nhan("Phần mềm mượn – trả sách", 10, FontStyle.Regular, Theme.ChuPhu),
            Theme.Nhan("Tên đăng nhập", 10, FontStyle.Bold), txtTen,
            Theme.Nhan("Mật khẩu", 10, FontStyle.Bold), txtMatKhau,
            lblLoi, btn));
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
