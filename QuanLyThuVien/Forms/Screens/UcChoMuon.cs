using System.Data;
using QuanLyThuVien.Data;
using QuanLyThuVien.Rules;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms.Screens;

// ① Bạn đọc ② Sách mượn ③ Xác nhận.
// Client kiểm tra thẻ → quá hạn → nợ → từng cuốn → sách mật → hạn mức, tính hạn trả; rồi mới gọi sp_MuonSach.
public class UcChoMuon : ManHinh
{
    readonly TextBox txtSoThe = Theme.O(240), txtMaDKCB = Theme.O(240);
    readonly Label lblBanDoc = Theme.Nhan(""), lblDieuKien = Theme.Nhan(""), lblChiTiet = Theme.Nhan("", 10, FontStyle.Regular, Theme.Loi.Chu), lblTong = Theme.Nhan("", 11, FontStyle.Bold);
    readonly DataGridView dgv = Theme.Bang("Quét số thẻ bạn đọc, rồi quét mã ĐKCB để thêm cuốn vào phiếu.");
    readonly Button btnBo = Theme.Nut("Bỏ cuốn đã chọn", false), btnLuu = Theme.Nut("Lưu phiếu mượn");
    DataRow? banDoc;      // khác null khi bạn đọc được phép mượn
    int dangMuon;

    public UcChoMuon() : base("Cho mượn", "Quét số thẻ bạn đọc, rồi quét mã ĐKCB từng cuốn (Enter để thêm cuốn).")
    {
        Theme.Cot(dgv, "Ma", "Mã ĐKCB", 90);
        Theme.Cot(dgv, "TieuDe", "Nhan đề", 230);
        Theme.Cot(dgv, "Loai", "Loại", 70);
        Theme.Cot(dgv, "HanTra", "Hạn trả", 80);
        Theme.Cot(dgv, "KiemTra", "Kiểm tra", 170);
        lblDieuKien.Visible = false;

        var trai = Theme.The(Theme.Doc(Theme.Buoc("① Bạn đọc"), Theme.Nhan("Số thẻ", 10, FontStyle.Regular, Theme.ChuPhu),
                                       txtSoThe, lblBanDoc, lblDieuKien, lblChiTiet, new Panel()));
        var phai = Theme.The(Theme.Doc(Theme.Buoc("② Sách mượn"), Theme.Ngang(Theme.Nhan("Mã ĐKCB"), txtMaDKCB, btnBo), dgv));
        Than.Controls.Add(Theme.HaiCot(trai, phai, Theme.ThanhDuoi(Theme.Buoc("③ Xác nhận"), lblTong, btnLuu), 34));
        ODauTien = txtSoThe;

        Theme.KhiQuet(txtSoThe, () => Thu(NapBanDoc));
        txtMaDKCB.KeyDown += (s, e) =>
        {
            if (e.KeyCode != Keys.Enter) return;
            e.SuppressKeyPress = true;
            var ma = txtMaDKCB.Text;
            txtMaDKCB.Clear();
            Thu(() => ThemCuon(ma));
            txtMaDKCB.Focus();      // máy quét gửi Enter sau mã: con trỏ quay lại ô mã
        };
        btnBo.Click += (s, e) =>
        {
            foreach (DataGridViewRow r in dgv.SelectedRows) dgv.Rows.Remove(r);
            CapNhat();
            txtMaDKCB.Focus();
        };
        btnLuu.Click += (s, e) => Luu();
        CapNhat();
    }

    void NapBanDoc()
    {
        AnBao();
        dgv.Rows.Clear();
        banDoc = null;
        dangMuon = 0;
        lblBanDoc.Text = "";
        lblChiTiet.Text = "";
        lblDieuKien.Visible = false;
        CapNhat();

        var bd = ThuVienRepo.BanDocTheoThe(txtSoThe.Text);
        if (bd == null) { BaoLoi("Không có bạn đọc với số thẻ này."); return; }
        int ma = (int)bd["MaBanDoc"];
        var dm = ThuVienRepo.SachDangMuon(ma);
        var no = ThuVienRepo.KhoanNo(ma);
        var ngay = Phien.Ngay;

        dangMuon = dm.Rows.Count;
        int quaHan = dm.AsEnumerable().Count(r => (DateTime)r["HanTra"] < ngay);
        long tongNo = no.AsEnumerable().Sum(r => Convert.ToInt64(r["SoTien"]));
        lblBanDoc.Text = $"{bd["HoTen"]}\n{Theme.TenLoaiBanDoc(bd)} · {bd["SoThe"]}\n" +
                         $"Đang mượn: {dangMuon}/{CauHinh.HanMuc} · Quá hạn: {quaHan} · Nợ: {Theme.Tien(tongNo)}";

        var loi = QuyTac.KiemTraBanDoc(bd, dm, no, ngay);
        if (loi.Count == 0)
        {
            Theme.TrangThai(lblDieuKien, Theme.HopLe, "Hợp lệ – được mượn");
            banDoc = bd;
        }
        else
        {
            Theme.TrangThai(lblDieuKien, Theme.Loi, "Bị chặn:\n• " + string.Join("\n• ", loi));
            lblChiTiet.Text = ChiTietChan(dm, no, ngay);
        }
        CapNhat();
        if (banDoc != null) txtMaDKCB.Focus();
    }

    // Cuốn quá hạn và khoản nợ cụ thể, để nhân viên biết bạn đọc cần trả/nộp gì
    static string ChiTietChan(DataTable dm, DataTable no, DateTime ngay)
    {
        var dong = new List<string>();
        foreach (var r in dm.AsEnumerable().Where(r => (DateTime)r["HanTra"] < ngay))
            dong.Add($"Quá hạn {(ngay - (DateTime)r["HanTra"]).Days} ngày: {r["MaDKCB"]} – {r["TieuDe"]}");
        foreach (DataRow r in no.Rows)
            dong.Add($"{Theme.TenKhoan(r)}: {r["MaDKCB"]}" +
                     ((string)r["LoaiKhoan"] == "CHO_SACH" ? " – chờ mang sách" : $" – {Theme.Tien(Convert.ToInt64(r["SoTien"]))}"));
        return string.Join("\n", dong);
    }

    void ThemCuon(string nhap)
    {
        var ma = nhap.Trim().ToUpperInvariant();
        if (ma == "" || banDoc == null) return;
        AnBao();
        var daQuet = dgv.Rows.Cast<DataGridViewRow>().Select(r => (string)r.Cells["Ma"].Value!).ToList();
        if (daQuet.Contains(ma)) { BaoLoi($"Cuốn {ma} đã có trong danh sách."); return; }

        var cuon = ThuVienRepo.CuonSach(ma);
        var loi = QuyTac.KiemTraCuon(cuon, (string)banDoc["LoaiBanDoc"], daQuet);
        ChinhSach? cs = null;
        string han = "", loai = "";
        if (cuon != null)
            loai = (string)cuon["MaLoai"] + (Convert.ToInt32(cuon["DoMat"]) > 0 ? " · Mật" : "");
        if (loi == null)
        {
            cs = CauHinh.HieuLuc(cuon!);
            han = Theme.Ngay(TinhTien.HanTra(Phien.Ngay, cs));
        }
        int i = dgv.Rows.Add(ma, cuon?["TieuDe"] ?? "—", loai, han, loi ?? "Hợp lệ");
        dgv.Rows[i].Tag = cs;     // chỉ cuốn hợp lệ mới có chính sách → mới được lưu
        Theme.ToMau(dgv.Rows[i].Cells["KiemTra"], loi == null ? Theme.HopLe : Theme.Loi);
        CapNhat();
    }

    void CapNhat()
    {
        int hopLe = dgv.Rows.Cast<DataGridViewRow>().Count(r => r.Tag is ChinhSach);
        int sau = dangMuon + hopLe;
        lblTong.Text = $"Hợp lệ: {hopLe}   ·   Bị chặn: {dgv.Rows.Count - hopLe}   ·   Sau khi mượn: {sau}/{CauHinh.HanMuc}";
        lblTong.ForeColor = sau > CauHinh.HanMuc ? Theme.CanhBao.Chu : Theme.Chu;
        txtMaDKCB.Enabled = banDoc != null;
        btnLuu.Enabled = banDoc != null && hopLe > 0;
        btnBo.Enabled = dgv.Rows.Count > 0;
    }

    void Luu()
    {
        if (banDoc == null) return;
        var ngay = Phien.Ngay;    // một ngày cho cả hạn trả và tham số @Ngay
        var ds = dgv.Rows.Cast<DataGridViewRow>().Where(r => r.Tag is ChinhSach)
                    .Select(r => ((string)r.Cells["Ma"].Value!, TinhTien.HanTra(ngay, (ChinhSach)r.Tag!))).ToList();
        bool vuot = QuyTac.VuotHanMuc(dangMuon, ds.Count);
        if (vuot && MessageBox.Show(
                $"Sau khi mượn, bạn đọc giữ {dangMuon + ds.Count} cuốn, vượt hạn mức {CauHinh.HanMuc} cuốn.\n\n" +
                $"Nhân viên {Phien.HoTen} xác nhận cho mượn vượt hạn mức?",
                "Xác nhận vượt hạn mức", MessageBoxButtons.YesNo, MessageBoxIcon.Warning) != DialogResult.Yes)
            return;

        var dsMa = ds.Select(x => x.Item1).ToList();
        try
        {
            int maPhieu = ThuVienRepo.LuuPhieuMuon((int)banDoc["MaBanDoc"], Phien.MaNV, ds, vuot, vuot ? Phien.MaNV : null, ngay);
            Thu(NapBanDoc);
            ThanhCong($"Đã lưu phiếu mượn PM-{maPhieu}: {ds.Count} cuốn.");
        }
        catch (Exception ex)
        {
            LoiMayChu(ex);
            // Nạp lại để màn hình khớp CSDL: cuốn quầy khác vừa mượn sẽ hiện "không trên giá"
            Thu(() => { NapBanDoc(); foreach (var m in dsMa) ThemCuon(m); });
        }
    }

    // Quay lại trang: đọc lại bạn đọc đang mở, kiểm tra lại các cuốn đã quét (có thể đã đổi ở màn khác)
    protected override void NapLai()
    {
        if (lblBanDoc.Text == "") return;
        var dsMa = dgv.Rows.Cast<DataGridViewRow>().Select(r => (string)r.Cells["Ma"].Value!).ToList();
        Thu(() => { NapBanDoc(); foreach (var m in dsMa) ThemCuon(m); });
    }
}
