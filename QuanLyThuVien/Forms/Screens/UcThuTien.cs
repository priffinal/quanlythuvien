using System.Data;
using QuanLyThuVien.Data;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms.Screens;

// ① Bạn đọc ② Chọn khoản ③ Xác nhận. Client cộng tổng các khoản chọn; khoản đền bằng sách chỉ hiện "Chờ mang sách".
public class UcThuTien : ManHinh
{
    readonly TextBox txtSoThe = Theme.O(240);
    readonly Label lblBanDoc = Theme.Nhan(""), lblTongNo = Theme.Nhan(""), lblDaChon = Theme.Nhan("", 12, FontStyle.Bold);
    readonly DataGridView dgv = Theme.Bang("Quét số thẻ bạn đọc để xem các khoản chưa nộp.");
    readonly Button btnThu = Theme.Nut("Thu tiền"), btnChonHet = Theme.Nut("Chọn tất cả", false);
    DataRow? banDoc;

    public UcThuTien() : base("Thu tiền", "Quét số thẻ bạn đọc, chọn các khoản bạn đọc nộp rồi bấm Thu tiền.")
    {
        dgv.ReadOnly = false;
        dgv.Columns.Add(new DataGridViewCheckBoxColumn
        {
            Name = "Chon", HeaderText = "Chọn", AutoSizeMode = DataGridViewAutoSizeColumnMode.None,
            Width = TextRenderer.MeasureText("Chọn", dgv.ColumnHeadersDefaultCellStyle.Font).Width + 24   // giãn theo DPI
        });
        foreach (var c in new[]
                 {
                     Theme.Cot(dgv, "Khoan", "Khoản", 140), Theme.Cot(dgv, "Ma", "Mã ĐKCB", 90),
                     Theme.Cot(dgv, "Ngay", "Ngày", 80), Theme.Cot(dgv, "SoTien", "Số tiền", 90, true)
                 })
            c.ReadOnly = true;
        lblTongNo.Visible = false;

        var trai = Theme.The(Theme.Doc(Theme.Buoc("① Bạn đọc"), Theme.Nhan("Số thẻ", 10, FontStyle.Regular, Theme.ChuPhu),
                                       txtSoThe, lblBanDoc, lblTongNo, new Panel()));
        var phai = Theme.The(Theme.Doc(Theme.Buoc("② Chọn khoản nộp"), dgv));
        Than.Controls.Add(Theme.HaiCot(trai, phai, Theme.ThanhDuoi(Theme.Buoc("③ Xác nhận"), lblDaChon, btnChonHet, btnThu), 32));
        ODauTien = txtSoThe;

        Theme.KhiQuet(txtSoThe, () => Thu(Nap));
        dgv.CurrentCellDirtyStateChanged += (s, e) => { if (dgv.IsCurrentCellDirty) dgv.CommitEdit(DataGridViewDataErrorContexts.Commit); };
        dgv.CellValueChanged += (s, e) => CapNhat();
        btnThu.Click += (s, e) => ThuTien();
        btnChonHet.Click += (s, e) => ChonHet();
        CapNhat();
    }

    public void MoVoiThe(string soThe)
    {
        txtSoThe.Text = soThe;
        Thu(Nap);
    }

    void Nap()
    {
        AnBao();
        dgv.Rows.Clear();
        banDoc = null;
        lblBanDoc.Text = "";
        lblTongNo.Visible = false;
        CapNhat();
        var bd = ThuVienRepo.BanDocTheoThe(txtSoThe.Text);
        if (bd == null) { BaoLoi("Không có bạn đọc với số thẻ này."); return; }
        banDoc = bd;

        var no = ThuVienRepo.KhoanNo((int)bd["MaBanDoc"]);
        lblBanDoc.Text = $"{bd["HoTen"]}\n{Theme.TenLoaiBanDoc(bd)} · {bd["SoThe"]}";
        long tong = no.AsEnumerable().Sum(r => Convert.ToInt64(r["SoTien"]));
        int choSach = no.AsEnumerable().Count(r => (string)r["LoaiKhoan"] == "CHO_SACH");
        if (no.Rows.Count == 0) Theme.TrangThai(lblTongNo, Theme.HopLe, "Không còn nợ");
        else Theme.TrangThai(lblTongNo, Theme.Loi, $"Tổng nợ: {Theme.Tien(tong)}" + (choSach > 0 ? $"\nChờ mang {choSach} cuốn sách đền" : ""));

        foreach (DataRow r in no.Rows)
        {
            bool cho = (string)r["LoaiKhoan"] == "CHO_SACH";
            int i = dgv.Rows.Add(false, Theme.TenKhoan(r), r["MaDKCB"], r["Ngay"] is DateTime d ? Theme.Ngay(d) : "",
                                 cho ? "Chờ mang sách" : Theme.Tien(Convert.ToInt64(r["SoTien"])));
            dgv.Rows[i].Tag = r;
            if (cho)
            {
                dgv.Rows[i].Cells["Chon"].ReadOnly = true;
                Theme.ToMau(dgv.Rows[i].Cells["SoTien"], Theme.CanhBao);
            }
        }
        CapNhat();
    }

    List<DataRow> DaChon() => dgv.Rows.Cast<DataGridViewRow>()
        .Where(r => r.Cells["Chon"].Value is true).Select(r => (DataRow)r.Tag!).ToList();

    void CapNhat()
    {
        var chon = DaChon();
        lblDaChon.Text = $"Đã chọn {chon.Count} khoản   ·   Thu: {Theme.Tien(chon.Sum(r => Convert.ToInt64(r["SoTien"])))}";
        btnThu.Enabled = chon.Count > 0;
        var coTheChon = CoTheChon().ToList();
        btnChonHet.Enabled = coTheChon.Count > 0;
        btnChonHet.Text = coTheChon.Count > 0 && coTheChon.All(o => o.Value is true) ? "Bỏ chọn tất cả" : "Chọn tất cả";
    }

    // Ô chọn của các khoản tiền (khoản chờ mang sách không chọn được)
    IEnumerable<DataGridViewCell> CoTheChon() => dgv.Rows.Cast<DataGridViewRow>()
        .Select(r => r.Cells["Chon"]).Where(o => !o.ReadOnly);

    // Bạn đọc thường nộp hết một lần: chọn tất cả; đã chọn hết thì bỏ chọn
    void ChonHet()
    {
        var o = CoTheChon().ToList();
        bool chon = !o.All(x => x.Value is true);
        foreach (var x in o) x.Value = chon;
        CapNhat();
    }

    void ThuTien()
    {
        if (banDoc == null) return;
        var chon = DaChon();
        long tong = chon.Sum(r => Convert.ToInt64(r["SoTien"]));
        string ten = (string)banDoc["HoTen"];
        if (MessageBox.Show($"Thu {Theme.Tien(tong)} của {ten} ({chon.Count} khoản)?", "Xác nhận thu tiền",
                MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes)
            return;

        var ds = chon.Select(r => ((string)r["LoaiKhoan"], r["MaPhieuMuon"] as int?, r["MaDKCB"] as string, r["MaBienBan"] as int?));
        try
        {
            ThuVienRepo.NopTien(ds, Phien.MaNV, Phien.Ngay);
        }
        catch (Exception ex)
        {
            LoiMayChu(ex);
            Thu(Nap);
            return;
        }
        Thu(Nap);
        ThanhCong($"Đã thu {Theme.Tien(tong)} của {ten}.");
    }

    // Quay lại trang: đọc lại các khoản nợ (có thể vừa phát sinh ở Trả sách, Báo mất)
    protected override void NapLai()
    {
        if (banDoc != null) Thu(Nap);
    }
}
