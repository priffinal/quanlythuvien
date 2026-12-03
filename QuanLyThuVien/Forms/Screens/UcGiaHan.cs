using System.Data;
using QuanLyThuVien.Data;
using QuanLyThuVien.Rules;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms.Screens;

// ① Bạn đọc ② Chọn cuốn. Client kiểm tra thẻ, số lần gia hạn, quá hạn và tính hạn mới = hạn cũ + một chu kỳ.
public class UcGiaHan : ManHinh
{
    readonly TextBox txtSoThe = Theme.O(240);
    readonly Label lblBanDoc = Theme.Nhan(""), lblThe = Theme.Nhan("");
    readonly DataGridView dgv = Theme.Bang("Quét số thẻ bạn đọc để xem các cuốn đang mượn.");
    DataRow? banDoc;

    public UcGiaHan() : base("Gia hạn", "Quét số thẻ bạn đọc, bấm Gia hạn ở cuốn cần gia hạn.")
    {
        Theme.Cot(dgv, "Ma", "Mã ĐKCB", 90);
        Theme.Cot(dgv, "TieuDe", "Nhan đề", 200);
        Theme.Cot(dgv, "SoLan", "Đã gia hạn", 70);
        Theme.Cot(dgv, "HanTra", "Hạn hiện tại", 85);
        Theme.Cot(dgv, "HanMoi", "Hạn mới", 85);
        Theme.Cot(dgv, "GhiChu", "Ghi chú", 150);
        dgv.Columns.Add(new DataGridViewButtonColumn
        {
            Name = "Nut", HeaderText = "", FlatStyle = FlatStyle.Flat, AutoSizeMode = DataGridViewAutoSizeColumnMode.None,
            Width = TextRenderer.MeasureText("Gia hạn", dgv.Font).Width + 48   // giãn theo DPI
        });
        lblThe.Visible = false;

        var trai = Theme.The(Theme.Doc(Theme.Buoc("① Bạn đọc"), Theme.Nhan("Số thẻ", 10, FontStyle.Regular, Theme.ChuPhu),
                                       txtSoThe, lblBanDoc, lblThe, new Panel()));
        var phai = Theme.The(Theme.Doc(Theme.Buoc("② Chọn cuốn gia hạn"),
            Theme.Nhan($"Tối đa {CauHinh.SoLanGiaHan} lần; đã quá hạn thì không gia hạn; còn nợ vẫn được gia hạn.",
                       10, FontStyle.Regular, Theme.ChuPhu), dgv));
        Than.Controls.Add(Theme.HaiCot(trai, phai, null, 30));
        ODauTien = txtSoThe;

        Theme.KhiQuet(txtSoThe, () => Thu(Nap));
        dgv.CellContentClick += (s, e) =>
        {
            if (e.RowIndex >= 0 && dgv.Columns[e.ColumnIndex].Name == "Nut") GiaHan(dgv.Rows[e.RowIndex]);
        };
    }

    void Nap()
    {
        AnBao();
        dgv.Rows.Clear();
        banDoc = null;
        lblBanDoc.Text = "";
        lblThe.Visible = false;
        var bd = ThuVienRepo.BanDocTheoThe(txtSoThe.Text);
        if (bd == null) { BaoLoi("Không có bạn đọc với số thẻ này."); return; }
        banDoc = bd;

        var dm = ThuVienRepo.SachDangMuon((int)bd["MaBanDoc"]);
        var ngay = Phien.Ngay;
        lblBanDoc.Text = $"{bd["HoTen"]}\n{Theme.TenLoaiBanDoc(bd)} · {bd["SoThe"]}\nĐang mượn: {dm.Rows.Count} cuốn";
        if ((string)bd["TrangThaiThe"] == "KHOA") Theme.TrangThai(lblThe, Theme.Loi, "Thẻ đang bị khóa: không được gia hạn.");
        else if (dm.Rows.Count == 0) ThongTin("Bạn đọc không có sách đang mượn.");

        foreach (DataRow r in dm.Rows)
        {
            var loi = QuyTac.KiemTraGiaHan(bd, r, ngay);
            var hanTra = (DateTime)r["HanTra"];
            int i = dgv.Rows.Add(r["MaDKCB"], r["TieuDe"], $"{r["SoLanGiaHan"]}/{CauHinh.SoLanGiaHan}", Theme.Ngay(hanTra),
                                 loi == null ? Theme.Ngay(TinhTien.HanTra(hanTra, CauHinh.HieuLuc(r))) : "—",
                                 loi ?? "Được gia hạn", loi == null ? "Gia hạn" : "—");
            var dong = dgv.Rows[i];
            dong.Tag = loi == null ? r : null;     // chỉ dòng hợp lệ mới bấm được
            Theme.ToMau(dong.Cells["GhiChu"], loi == null ? Theme.HopLe : Theme.Loi);
            if (loi == null) Theme.ToMau(dong.Cells["Nut"], (Color.White, Theme.Navy));
            else dong.Cells["Nut"].Style.ForeColor = Theme.ChuPhu;
        }
    }

    void GiaHan(DataGridViewRow dong)
    {
        if (dong.Tag is not DataRow r || banDoc == null) return;
        var ngay = Phien.Ngay;
        var loi = QuyTac.KiemTraGiaHan(banDoc, r, ngay);
        if (loi != null) { BaoLoi(loi); return; }

        var hanMoi = TinhTien.HanTra((DateTime)r["HanTra"], CauHinh.HieuLuc(r));
        string ma = (string)r["MaDKCB"];
        try
        {
            ThuVienRepo.GiaHan((int)r["MaPhieuMuon"], ma, hanMoi, Phien.MaNV, ngay);
        }
        catch (Exception ex)
        {
            LoiMayChu(ex);
            Thu(Nap);
            return;
        }
        Thu(Nap);
        ThanhCong($"Đã gia hạn {ma} đến {Theme.Ngay(hanMoi)}.");
    }

    // Quay lại trang: đọc lại sách đang mượn của bạn đọc đang mở
    protected override void NapLai()
    {
        if (banDoc != null) Thu(Nap);
    }
}
