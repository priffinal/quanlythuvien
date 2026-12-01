using System.Data;
using QuanLyThuVien.Data;
using QuanLyThuVien.UI;

namespace QuanLyThuVien.Forms.Screens;

// ① Biên bản chờ sách ② Nhận sách. Cuốn đền thành bản sách mới, mã ĐKCB mới.
public class UcNhanSachDen : ManHinh
{
    readonly DataGridView dgv = Theme.Bang();
    readonly Label lblChon = Theme.Nhan(""), lblMaMoi = Theme.Nhan("", 16, FontStyle.Bold);
    readonly CheckBox chkDung = new()
    {
        Text = "Đã kiểm tra: cuốn mang đến đúng đầu sách, còn mới", AutoSize = true, Font = Theme.Phong(10),
        MinimumSize = new Size(0, 36), Margin = new Padding(0, 8, 0, 4)
    };
    readonly Button btnNhan = Theme.Nut("Nhận sách và cấp mã ĐKCB");

    DataRow? Dong => dgv.CurrentRow?.Tag as DataRow;

    public UcNhanSachDen() : base("Nhận sách đền", "Chọn biên bản đang chờ sách, kiểm tra cuốn bạn đọc mang đến rồi nhận.")
    {
        Theme.Cot(dgv, "BienBan", "Biên bản", 60);
        Theme.Cot(dgv, "NgayLap", "Ngày lập", 80);
        Theme.Cot(dgv, "BanDoc", "Bạn đọc", 150);
        Theme.Cot(dgv, "LyDo", "Lý do", 80);
        Theme.Cot(dgv, "MaCu", "Mã cũ", 90);
        Theme.Cot(dgv, "TieuDe", "Đầu sách", 200);
        lblMaMoi.Visible = false;

        var trai = Theme.The(Theme.Doc(Theme.Buoc("① Biên bản chờ sách đền"), dgv));
        var phai = Theme.The(Theme.Doc(Theme.Buoc("② Nhận sách"), lblChon, chkDung, btnNhan, lblMaMoi, new Panel()));
        Than.Controls.Add(Theme.HaiCot(trai, phai, null, 62));

        dgv.SelectionChanged += (s, e) => ChonDong();
        chkDung.CheckedChanged += (s, e) => btnNhan.Enabled = chkDung.Checked && Dong != null;
        btnNhan.Click += (s, e) => Nhan();
        // Nạp sau khi bảng đã hiện: lúc Load bảng chưa có dòng hiện hành nên chưa tự chọn được biên bản đầu
        Load += (s, e) => BeginInvoke(new Action(() => Thu(Nap)));
    }

    void Nap()
    {
        dgv.Rows.Clear();
        var dt = ThuVienRepo.BienBanChoSach();
        foreach (DataRow r in dt.Rows)
        {
            int i = dgv.Rows.Add(r["MaBienBan"], Theme.Ngay((DateTime)r["NgayLap"]), $"{r["HoTen"]} ({r["SoThe"]})",
                                 (string)r["LoaiSuCo"] == "MAT" ? "Mất sách" : "Hỏng bìa", r["MaDKCBCu"], r["TieuDe"]);
            dgv.Rows[i].Tag = r;
        }
        if (dt.Rows.Count == 0) ThongTin("Không có biên bản nào đang chờ sách đền.");
        ChonDong();
    }

    void ChonDong()
    {
        var r = Dong;
        chkDung.Checked = false;
        chkDung.Enabled = r != null;
        btnNhan.Enabled = false;
        lblChon.Text = r == null
            ? "Chọn một biên bản ở bảng bên trái."
            : $"Biên bản {r["MaBienBan"]} · {r["HoTen"]}\nĐầu sách phải đền: {r["TieuDe"]}\nMã cuốn cũ: {r["MaDKCBCu"]}";
    }

    void Nhan()
    {
        var r = Dong;
        if (r == null || !chkDung.Checked) return;
        string maMoi;
        try
        {
            maMoi = ThuVienRepo.NhanSachDen((int)r["MaBienBan"], Phien.MaNV, Phien.Ngay);
        }
        catch (Exception ex)
        {
            LoiMayChu(ex);
            Thu(Nap);
            return;
        }
        Thu(Nap);
        Theme.TrangThai(lblMaMoi, Theme.HopLe, $"Mã ĐKCB mới: {maMoi}\nDán nhãn mã này lên cuốn sách đền.");
        ThanhCong($"Đã nhận sách đền cho biên bản {r["MaBienBan"]}, cấp mã {maMoi}.");
    }
}
