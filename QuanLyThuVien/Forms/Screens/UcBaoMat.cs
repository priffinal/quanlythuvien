using System.Data;
using QuanLyThuVien.Data;
using QuanLyThuVien.Rules;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms.Screens;

// ① Chọn lượt mượn ② Tiền phạt và hình thức đền. Client tính phạt đến ngày báo mất và tiền đền.
public class UcBaoMat : ManHinh
{
    readonly TextBox txtSoThe = Theme.O(240);
    readonly TextBox txtKyLuat = new()
    {
        Multiline = true, Height = 88, Width = 420, Font = Theme.Phong(11), BorderStyle = BorderStyle.FixedSingle
    };
    readonly Label lblBanDoc = Theme.Nhan(""), lblSach = Theme.Nhan(""), lblPhat = Theme.Nhan(""), lblTong = Theme.Nhan("", 12, FontStyle.Bold),
                   lblKyLuat = Theme.Nhan("Nội dung kỷ luật (bắt buộc với sách mật)", 10, FontStyle.Bold, Theme.Loi.Chu);
    readonly RadioButton rbGiaBia = Theme.Chon(""), rbSachMoi = Theme.Chon(""), rbTheoTrang = Theme.Chon("");
    readonly DataGridView dgv = Theme.Bang("Quét số thẻ bạn đọc để xem các cuốn đang mượn.");
    readonly Button btnLap = Theme.Nut("Lập biên bản mất sách");
    readonly Control pnlChiTiet;

    DataRow? Luot => dgv.CurrentRow?.Tag as DataRow;

    public UcBaoMat() : base("Báo mất", "Quét số thẻ bạn đọc, chọn cuốn bị mất, chọn hình thức đền rồi lập biên bản.")
    {
        Theme.Cot(dgv, "Ma", "Mã ĐKCB", 90);
        Theme.Cot(dgv, "TieuDe", "Nhan đề", 200);
        Theme.Cot(dgv, "HanTra", "Hạn trả", 80);
        Theme.Cot(dgv, "TinhTrang", "Tình trạng", 110);

        pnlChiTiet = Theme.Chong(lblSach, lblPhat, Theme.Nhan("Hình thức đền", 10, FontStyle.Bold),
                                 Theme.Chong(rbGiaBia, rbSachMoi, rbTheoTrang), lblKyLuat, txtKyLuat, lblTong, btnLap);
        pnlChiTiet.Visible = false;

        var trai = Theme.The(Theme.Doc(Theme.Buoc("① Chọn lượt mượn"), Theme.Ngang(Theme.Nhan("Số thẻ"), txtSoThe), lblBanDoc, dgv));
        var phai = Theme.The(Theme.Doc(Theme.Buoc("② Tiền phạt và hình thức đền"), pnlChiTiet, new Panel()));
        Than.Controls.Add(Theme.HaiCot(trai, phai, null, 50));
        ODauTien = txtSoThe;

        Theme.KhiQuet(txtSoThe, () => Thu(Nap));
        dgv.SelectionChanged += (s, e) => HienLuot();
        foreach (var rb in new[] { rbGiaBia, rbSachMoi, rbTheoTrang })
            rb.CheckedChanged += (s, e) => { if (rb.Checked) CapNhat(); };
        btnLap.Click += (s, e) => Lap();
    }

    void Nap()
    {
        AnBao();
        dgv.Rows.Clear();
        pnlChiTiet.Visible = false;
        lblBanDoc.Text = "";
        var bd = ThuVienRepo.BanDocTheoThe(txtSoThe.Text);
        if (bd == null) { BaoLoi("Không có bạn đọc với số thẻ này."); return; }

        // Thẻ khóa vẫn được báo mất
        lblBanDoc.Text = $"{bd["HoTen"]} · {Theme.TenLoaiBanDoc(bd)} · {bd["SoThe"]}" +
                         ((string)bd["TrangThaiThe"] == "KHOA" ? "\n(Thẻ khóa: vẫn được báo mất)" : "");
        var dm = ThuVienRepo.SachDangMuon((int)bd["MaBanDoc"]);
        if (dm.Rows.Count == 0) ThongTin("Bạn đọc không có sách đang mượn.");
        foreach (DataRow r in dm.Rows)
        {
            int tre = (Phien.Ngay - (DateTime)r["HanTra"]).Days;
            int i = dgv.Rows.Add(r["MaDKCB"], r["TieuDe"], Theme.Ngay((DateTime)r["HanTra"]), tre > 0 ? $"Quá hạn {tre} ngày" : "Còn hạn");
            dgv.Rows[i].Tag = r;
            Theme.ToMau(dgv.Rows[i].Cells["TinhTrang"], tre > 0 ? Theme.CanhBao : Theme.HopLe);
        }
        HienLuot();
    }

    void HienLuot()
    {
        var r = Luot;
        pnlChiTiet.Visible = r != null;
        if (r == null) return;

        int doMat = Convert.ToInt32(r["DoMat"]), soTrang = (int)r["SoTrang"];
        int? giaBia = r["GiaBia"] as int?;
        lblSach.Text = $"{r["TieuDe"]} ({r["MaDKCB"]})\nSố trang: {soTrang} · Giá bìa: {(giaBia is int g ? Theme.Tien(g) : "không có")}" +
                       (doMat > 0 ? " · SÁCH MẬT" : "");
        int phat = TinhTien.Phat((DateTime)r["HanTra"], Phien.Ngay, CauHinh.HieuLuc(r));
        if (phat > 0) Theme.TrangThai(lblPhat, Theme.CanhBao, $"Phạt quá hạn đến ngày báo mất ({Theme.Ngay(Phien.Ngay)}): {Theme.Tien(phat)}");
        else Theme.TrangThai(lblPhat, Theme.HopLe, "Chưa quá hạn – không phạt");

        // Chỉ bật các hình thức đền được phép
        var cach = TinhTien.CachDenMat(doMat, soTrang, giaBia).ToDictionary(x => x.HinhThuc, x => x.SoTien);
        rbGiaBia.Enabled = cach.TryGetValue("GIA_BIA_X5", out int tienBia);
        rbGiaBia.Text = $"{CauHinh.HeSoDen} × giá bìa" + (rbGiaBia.Enabled ? $" = {Theme.Tien(tienBia)}" : " (không áp dụng)");
        rbSachMoi.Enabled = cach.ContainsKey("SACH_THAY_THE");
        rbSachMoi.Text = "Đền bằng cuốn mới cùng đầu sách" + (rbSachMoi.Enabled ? "" : " (không áp dụng)");
        rbTheoTrang.Enabled = cach.TryGetValue("THEO_TRANG", out int tienTrang);
        rbTheoTrang.Text = $"{Theme.Tien(CauHinh.DenTheoTrang)}/trang × {soTrang} trang" +
                           (rbTheoTrang.Enabled ? $" = {Theme.Tien(tienTrang)}" : " (không áp dụng)");
        (rbGiaBia.Enabled ? rbGiaBia : rbTheoTrang).Checked = true;

        lblKyLuat.Visible = txtKyLuat.Visible = doMat > 0;
        txtKyLuat.Clear();
        CapNhat();
    }

    (string HinhThuc, int SoTien) HinhThucDen(DataRow r)
    {
        string ht = rbGiaBia.Checked ? "GIA_BIA_X5" : rbSachMoi.Checked ? "SACH_THAY_THE" : "THEO_TRANG";
        var cach = TinhTien.CachDenMat(Convert.ToInt32(r["DoMat"]), (int)r["SoTrang"], r["GiaBia"] as int?);
        return cach.First(x => x.HinhThuc == ht);
    }

    void CapNhat()
    {
        var r = Luot;
        if (r == null) return;
        int phat = TinhTien.Phat((DateTime)r["HanTra"], Phien.Ngay, CauHinh.HieuLuc(r));
        var (ht, den) = HinhThucDen(r);
        lblTong.Text = $"Tổng phải nộp: {Theme.Tien(phat + den)}" + (ht == "SACH_THAY_THE" ? "  + mang cuốn mới" : "");
    }

    void Lap()
    {
        var r = Luot;
        if (r == null) return;
        string? kyLuat = txtKyLuat.Text.Trim();
        if (kyLuat == "") kyLuat = null;
        if (Convert.ToInt32(r["DoMat"]) > 0 && kyLuat == null)
        {
            BaoLoi("Sách mật: phải nhập nội dung kỷ luật.");
            txtKyLuat.Focus();
            return;
        }

        var ngay = Phien.Ngay;
        int phat = TinhTien.Phat((DateTime)r["HanTra"], ngay, CauHinh.HieuLuc(r));
        var (ht, den) = HinhThucDen(r);
        string ma = (string)r["MaDKCB"];
        if (MessageBox.Show($"Lập biên bản mất {ma}?\nPhạt: {Theme.Tien(phat)} · Đền: {(ht == "SACH_THAY_THE" ? "bằng cuốn mới" : Theme.Tien(den))}",
                "Xác nhận báo mất", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes)
            return;
        try
        {
            ThuVienRepo.BaoMat((int)r["MaPhieuMuon"], ma, phat, ht, den, kyLuat, Phien.MaNV, ngay);
        }
        catch (Exception ex)
        {
            LoiMayChu(ex);
            Thu(Nap);
            return;
        }
        Thu(Nap);
        ThanhCong($"Đã lập biên bản mất {ma}." + (ht == "SACH_THAY_THE"
            ? " Bạn đọc mang cuốn mới tới mục Nhận sách đền."
            : $" Bạn đọc nộp {Theme.Tien(phat + den)} ở mục Thu tiền."));
    }

    // Quay lại trang: đọc lại sách đang mượn, chọn lại cuốn đang chọn trước đó
    protected override void NapLai()
    {
        if (lblBanDoc.Text == "") return;
        var ma = Luot?["MaDKCB"] as string;
        Thu(Nap);
        var dong = dgv.Rows.Cast<DataGridViewRow>().FirstOrDefault(r => (string)r.Cells["Ma"].Value! == ma);
        if (dong != null) dgv.CurrentCell = dong.Cells[0];
    }
}
