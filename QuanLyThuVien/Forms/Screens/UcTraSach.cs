using System.Data;
using QuanLyThuVien.Data;
using QuanLyThuVien.Rules;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms.Screens;

// ① Cuốn đang trả ② Đã nhận trong phiên. Client tính phạt lũy tiến, đền hỏng trang; hỏng bìa lập biên bản đền sách.
public class UcTraSach : ManHinh
{
    readonly TextBox txtMaDKCB = Theme.O(240);
    readonly Label lblLuot = Theme.Nhan(""), lblPhat = Theme.Nhan(""), lblHongBia = Theme.Nhan(""),
                   lblSoTrang = Theme.Nhan("Số trang hỏng (nhân viên đếm):"), lblTong = Theme.Nhan("", 12, FontStyle.Bold);
    readonly RadioButton rbBinhThuong = Theme.Chon("Bình thường"), rbHongTrang = Theme.Chon("Hỏng trang"), rbHongBia = Theme.Chon("Hỏng bìa");
    readonly NumericUpDown nudSoTrang = new() { Width = 100, Font = Theme.Phong(13), Minimum = 1 };
    readonly Button btnXacNhan = Theme.Nut("Xác nhận trả"), btnSangThuTien = Theme.Nut("Sang Thu tiền →", false);
    readonly DataGridView dgv = Theme.Bang("Chưa nhận cuốn nào trong phiên này.");
    readonly Control pnlLuot;
    DataRow? luot;
    string? soTheVuaTra;

    public UcTraSach() : base("Trả sách", "Quét mã ĐKCB cuốn bạn đọc trả, chọn tình trạng rồi xác nhận.")
    {
        Theme.Cot(dgv, "Ma", "Mã ĐKCB", 90);
        Theme.Cot(dgv, "TieuDe", "Nhan đề", 190);
        Theme.Cot(dgv, "BanDoc", "Bạn đọc", 90);
        Theme.Cot(dgv, "TinhTrang", "Tình trạng", 100);
        Theme.Cot(dgv, "Phat", "Phạt", 80, true);
        Theme.Cot(dgv, "Den", "Đền", 80, true);

        rbBinhThuong.Checked = true;
        Theme.TrangThai(lblHongBia, Theme.CanhBao,
            "Phải đền bằng cuốn mới cùng đầu sách.\nCuốn hỏng chuyển trạng thái HONG, không lên giá.");
        pnlLuot = Theme.Chong(lblLuot, lblPhat, Theme.Nhan("Tình trạng khi trả", 10, FontStyle.Bold),
                              Theme.Ngang(rbBinhThuong, rbHongTrang, rbHongBia), Theme.Ngang(lblSoTrang, nudSoTrang),
                              lblHongBia, lblTong, btnXacNhan);
        pnlLuot.Visible = false;

        var trai = Theme.The(Theme.Doc(Theme.Buoc("① Cuốn đang trả"), Theme.Ngang(Theme.Nhan("Mã ĐKCB"), txtMaDKCB), pnlLuot, new Panel()));
        var phai = Theme.The(Theme.Doc(Theme.Buoc("② Đã nhận trong phiên"), Theme.Ngang(btnSangThuTien), dgv));
        Than.Controls.Add(Theme.HaiCot(trai, phai, null, 45));
        ODauTien = txtMaDKCB;

        Theme.KhiQuet(txtMaDKCB, () => Thu(Quet));
        foreach (var rb in new[] { rbBinhThuong, rbHongTrang, rbHongBia })
            rb.CheckedChanged += (s, e) => { if (rb.Checked) CapNhat(); };
        nudSoTrang.ValueChanged += (s, e) => CapNhat();
        btnXacNhan.Click += (s, e) => XacNhan();
        btnSangThuTien.Enabled = false;
        btnSangThuTien.Click += (s, e) => { if (soTheVuaTra != null) ((FrmMain)FindForm()!).MoThuTien(soTheVuaTra); };
    }

    void Quet()
    {
        AnBao();
        luot = null;
        pnlLuot.Visible = false;
        var ma = txtMaDKCB.Text.Trim().ToUpperInvariant();
        if (ma == "") return;
        var r = ThuVienRepo.LuotMoTheoMa(ma);
        if (r == null)
        {
            BaoLoi($"Cuốn {ma} không có lượt mượn đang mở.");
            txtMaDKCB.SelectAll();
            return;
        }

        var cs = CauHinh.HieuLuc(r);
        var han = (DateTime)r["HanTra"];
        int tre = (Phien.Ngay - han).Days;
        lblLuot.Text = $"{r["TieuDe"]}\nNgười mượn: {r["HoTen"]} ({r["SoThe"]})\n" +
                       $"Ngày mượn: {Theme.Ngay((DateTime)r["NgayMuon"])} · Hạn trả: {Theme.Ngay(han)}";
        if (tre > 0)
        {
            int bac1 = Math.Min(tre, cs.Nguong), bac2 = tre - bac1;
            Theme.TrangThai(lblPhat, Theme.CanhBao,
                $"Quá hạn {tre} ngày: {bac1} ngày × {Theme.Tien(cs.Phat1)}" +
                (bac2 > 0 ? $" + {bac2} ngày × {Theme.Tien(cs.Phat2)}" : "") +
                $" = {Theme.Tien(TinhTien.Phat(han, Phien.Ngay, cs))}");
        }
        else Theme.TrangThai(lblPhat, Theme.HopLe, "Trả đúng hạn – không phạt");

        nudSoTrang.Maximum = (int)r["SoTrang"];
        nudSoTrang.Value = 1;
        luot = r;
        rbBinhThuong.Checked = true;
        pnlLuot.Visible = true;
        CapNhat();
    }

    void CapNhat()
    {
        if (luot == null) return;
        int phat = TinhTien.Phat((DateTime)luot["HanTra"], Phien.Ngay, CauHinh.HieuLuc(luot));
        int den = rbHongTrang.Checked ? TinhTien.DenHongTrang((int)nudSoTrang.Value, (int)luot["SoTrang"]) : 0;
        lblSoTrang.Visible = nudSoTrang.Visible = rbHongTrang.Checked;
        lblHongBia.Visible = rbHongBia.Checked;
        lblTong.Text = $"Phải nộp: {Theme.Tien(phat + den)}" +
                       (rbHongTrang.Checked ? $"  (phạt {Theme.Tien(phat)} + đền {nudSoTrang.Value} trang × {Theme.Tien(CauHinh.DenTheoTrang)})" : "");
        btnXacNhan.Text = rbHongBia.Checked ? "Lập biên bản đền sách"
                        : rbHongTrang.Checked ? "Xác nhận trả – hỏng trang" : "Xác nhận trả";
    }

    void XacNhan()
    {
        if (luot == null) return;
        var ngay = Phien.Ngay;
        string ma = (string)luot["MaDKCB"];
        int phat = TinhTien.Phat((DateTime)luot["HanTra"], ngay, CauHinh.HieuLuc(luot));
        string tt = rbHongTrang.Checked ? "HONG_TRANG" : rbHongBia.Checked ? "HONG_BIA" : "BINH_THUONG";
        int? soTrang = rbHongTrang.Checked ? (int)nudSoTrang.Value : null;
        int den = soTrang is int n ? TinhTien.DenHongTrang(n, (int)luot["SoTrang"]) : 0;
        try
        {
            ThuVienRepo.TraSach(ma, tt, phat, soTrang, den, Phien.MaNV, ngay);
        }
        catch (Exception ex)
        {
            LoiMayChu(ex);
            Thu(Quet);
            return;
        }

        string ttText = tt switch { "HONG_TRANG" => $"Hỏng {soTrang} trang", "HONG_BIA" => "Hỏng bìa", _ => "Bình thường" };
        dgv.Rows.Insert(0, ma, luot["TieuDe"], luot["SoThe"], ttText, Theme.Tien(phat), tt == "HONG_BIA" ? "Đền sách" : Theme.Tien(den));
        soTheVuaTra = (string)luot["SoThe"];
        btnSangThuTien.Enabled = true;
        luot = null;
        pnlLuot.Visible = false;
        txtMaDKCB.Clear();
        txtMaDKCB.Focus();
        ThanhCong(tt == "HONG_BIA"
            ? $"Đã nhận {ma} và lập biên bản đền sách. Bạn đọc mang cuốn mới tới mục Nhận sách đền."
            : $"Đã nhận {ma}." + (phat + den > 0 ? $" Bạn đọc phải nộp {Theme.Tien(phat + den)}." : ""));
    }

    // Quay lại trang: đọc lại lượt mượn của cuốn đang hiện; bảng "đã nhận trong phiên" giữ nguyên
    protected override void NapLai()
    {
        if (luot != null) Thu(Quet);
    }
}
