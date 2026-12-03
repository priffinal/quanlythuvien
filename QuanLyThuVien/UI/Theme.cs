using System.Data;

namespace QuanLyThuVien.UI;

// Màu, font và control dựng sẵn theo bản thiết kế: phẳng, không bóng đổ, ô nhập và nút cao 44px
public static class Theme
{
    static Color Hex(string h) => ColorTranslator.FromHtml(h);

    public static readonly Color Navy = Hex("#1F4E99"), NavyToi = Hex("#16325C"), Nen = Hex("#F4F5F7"),
        Vien = Hex("#E2E5EA"), Chu = Hex("#1A1D23"), ChuPhu = Hex("#5B6270");

    public static readonly (Color Chu, Color Nen)
        HopLe = (Hex("#1C7C4A"), Hex("#E7F6EC")),
        Loi = (Hex("#B42318"), Hex("#FDECEA")),
        CanhBao = (Hex("#9A3412"), Hex("#FFF1E2")),
        ThongTin = (Hex("#1F4E99"), Hex("#E8EEF8"));

    // Máy chưa cài Be Vietnam Pro thì dùng Segoe UI
    static readonly string TenFont =
        FontFamily.Families.Any(f => f.Name == "Be Vietnam Pro") ? "Be Vietnam Pro" : "Segoe UI";

    public static Font Phong(float co = 10, FontStyle kieu = FontStyle.Regular) => new(TenFont, co, kieu);

    public static string Tien(long so) => so.ToString("N0") + "đ";
    public static string Ngay(DateTime d) => d.ToString("dd/MM/yyyy");
    public static string TenLoaiBanDoc(DataRow bd) => (string)bd["LoaiBanDoc"] == "CB" ? "Cán bộ" : "Học viên";

    // Tên một dòng của v_KhoanNo
    public static string TenKhoan(DataRow r) => ((string)r["LoaiKhoan"], r["LoaiSuCo"] as string) switch
    {
        ("PHAT", _) => "Phạt quá hạn",
        ("DEN", "MAT") => "Đền mất sách",
        ("DEN", _) => "Đền hỏng trang",
        (_, "MAT") => "Đền bằng sách (mất)",
        _ => "Đền bằng sách (hỏng bìa)"
    };

    // ---------- Control ----------

    public static Label Nhan(string text, float co = 10, FontStyle kieu = FontStyle.Regular, Color? mau = null) => new()
    {
        Text = text, AutoSize = true, Font = Phong(co, kieu), ForeColor = mau ?? Chu, Margin = new Padding(0, 4, 12, 4)
    };

    public static Label Buoc(string text) => Nhan(text, 12, FontStyle.Bold, Navy);

    // Nhãn màu trạng thái: Hợp lệ, Bị chặn, Quá hạn…
    public static void TrangThai(Label l, (Color Chu, Color Nen) mau, string text)
    {
        l.Text = text;
        l.ForeColor = mau.Chu;
        l.BackColor = mau.Nen;
        l.Padding = new Padding(8, 6, 8, 6);
        l.Visible = true;
    }

    public static TextBox O(int rong = 260)
    {
        var o = new TextBox
        {
            Width = rong, AutoSize = false, Height = 44, Font = Phong(13), BorderStyle = BorderStyle.FixedSingle,
            Margin = new Padding(0, 4, 12, 4)
        };
        o.KeyDown += (s, e) =>
        {
            if (e.KeyCode != Keys.Escape) return;
            e.SuppressKeyPress = true;
            o.Clear();      // Esc xóa ô để quét lại
        };
        return o;
    }

    // Ô quét mã: Enter thì xử lý rồi chọn sẵn nội dung, lần quét sau ghi đè thay vì nối thêm
    public static void KhiQuet(TextBox o, Action xuLy)
    {
        o.KeyDown += (s, e) =>
        {
            if (e.KeyCode != Keys.Enter) return;
            e.SuppressKeyPress = true;
            xuLy();
            o.SelectAll();
        };
    }

    public static Button Nut(string text, bool chinh = true)
    {
        var b = new Button
        {
            Text = text, AutoSize = true, MinimumSize = new Size(120, 44), Padding = new Padding(12, 0, 12, 0),
            FlatStyle = FlatStyle.Flat, Font = Phong(10, FontStyle.Bold), Cursor = Cursors.Hand,
            Margin = new Padding(0, 4, 12, 4), ForeColor = chinh ? Color.White : Navy, UseVisualStyleBackColor = false
        };
        var nen = chinh ? Navy : Color.White;
        b.BackColor = nen;
        b.FlatAppearance.BorderColor = chinh ? Navy : Vien;
        b.EnabledChanged += (s, e) => b.BackColor = b.Enabled ? nen : Vien;
        return b;
    }

    public static RadioButton Chon(string text) => new()
    {
        Text = text, AutoSize = true, Font = Phong(10), MinimumSize = new Size(0, 36), Margin = new Padding(0, 2, 16, 2)
    };

    // goiY: dòng hướng dẫn hiện giữa bảng khi bảng chưa có dòng nào
    public static DataGridView Bang(string goiY = "")
    {
        var g = new DataGridView
        {
            Dock = DockStyle.Fill, BackgroundColor = Color.White, BorderStyle = BorderStyle.FixedSingle,
            RowHeadersVisible = false, AllowUserToAddRows = false, AllowUserToDeleteRows = false,
            AllowUserToResizeRows = false, ReadOnly = true, MultiSelect = false,
            SelectionMode = DataGridViewSelectionMode.FullRowSelect,
            AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill, EnableHeadersVisualStyles = false,
            ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.DisableResizing,
            ColumnHeadersHeight = 40, GridColor = Vien, Font = Phong(10),
            CellBorderStyle = DataGridViewCellBorderStyle.SingleHorizontal,
            ColumnHeadersBorderStyle = DataGridViewHeaderBorderStyle.None
        };
        g.RowTemplate.Height = 38;
        g.ColumnHeadersDefaultCellStyle.BackColor = ThongTin.Nen;
        g.ColumnHeadersDefaultCellStyle.ForeColor = Navy;
        g.ColumnHeadersDefaultCellStyle.SelectionBackColor = ThongTin.Nen;
        g.ColumnHeadersDefaultCellStyle.Font = Phong(10, FontStyle.Bold);
        g.ColumnHeadersDefaultCellStyle.WrapMode = DataGridViewTriState.False;
        g.DefaultCellStyle.SelectionBackColor = ThongTin.Nen;
        g.DefaultCellStyle.SelectionForeColor = Chu;
        g.DefaultCellStyle.Padding = new Padding(4, 0, 4, 0);
        if (goiY != "")
        {
            g.Paint += (s, e) =>
            {
                if (g.Rows.Count > 0) return;
                var vung = new Rectangle(16, g.ColumnHeadersHeight, g.Width - 32, g.Height - g.ColumnHeadersHeight);
                TextRenderer.DrawText(e.Graphics, goiY, g.Font, vung, ChuPhu,
                    TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.WordBreak);
            };
            g.RowsAdded += (s, e) => g.Invalidate();
            g.RowsRemoved += (s, e) => g.Invalidate();
        }
        return g;
    }

    public static DataGridViewColumn Cot(DataGridView g, string ten, string tieuDe, float rong = 100, bool canhPhai = false)
    {
        var c = g.Columns[g.Columns.Add(ten, tieuDe)];
        c.FillWeight = rong;
        c.MinimumWidth = TextRenderer.MeasureText(tieuDe, g.ColumnHeadersDefaultCellStyle.Font).Width + 20;   // tiêu đề không bị cắt "Mã Đ…"
        c.SortMode = DataGridViewColumnSortMode.NotSortable;
        if (canhPhai) c.DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleRight;
        return c;
    }

    public static void ToMau(DataGridViewCell o, (Color Chu, Color Nen) mau)
    {
        o.Style.ForeColor = o.Style.SelectionForeColor = mau.Chu;
        o.Style.BackColor = o.Style.SelectionBackColor = mau.Nen;
    }

    // ---------- Bố cục ----------

    public static FlowLayoutPanel Ngang(params Control[] cs)
    {
        var f = new FlowLayoutPanel { AutoSize = true, WrapContents = true, Margin = new Padding(0) };
        f.Controls.AddRange(cs);
        return f;
    }

    public static FlowLayoutPanel Chong(params Control[] cs)
    {
        var f = new FlowLayoutPanel
        {
            AutoSize = true, FlowDirection = FlowDirection.TopDown, WrapContents = false, Margin = new Padding(0)
        };
        f.Controls.AddRange(cs);
        return f;
    }

    // Xếp dọc: các dòng cao vừa nội dung, dòng cuối chiếm phần còn lại
    public static TableLayoutPanel Doc(params Control[] cs)
    {
        var t = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, RowCount = cs.Length, Margin = new Padding(0) };
        t.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        for (int i = 0; i < cs.Length; i++)
        {
            t.RowStyles.Add(i == cs.Length - 1 ? new RowStyle(SizeType.Percent, 100) : new RowStyle(SizeType.AutoSize));
            t.Controls.Add(cs[i], 0, i);
        }
        cs[^1].Dock = DockStyle.Fill;
        return t;
    }

    // Thẻ trắng viền xám
    public static Panel The(Control noiDung)
    {
        var p = new Panel { Dock = DockStyle.Fill, BackColor = Color.White, Padding = new Padding(16), Margin = new Padding(0, 0, 16, 16) };
        p.Paint += (s, e) =>
        {
            using var but = new Pen(Vien);
            e.Graphics.DrawRectangle(but, 0, 0, p.Width - 1, p.Height - 1);
        };
        noiDung.Dock = DockStyle.Fill;
        p.Controls.Add(noiDung);
        return p;
    }

    // Cột trái là ngữ cảnh, cột phải là danh sách thao tác, thanh xác nhận ở cuối
    public static TableLayoutPanel HaiCot(Control trai, Control phai, Control? duoi = null, float phanTramTrai = 40)
    {
        var t = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 2, Margin = new Padding(0) };
        t.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, phanTramTrai));
        t.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100 - phanTramTrai));
        t.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        t.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        t.Controls.Add(trai, 0, 0);
        t.Controls.Add(phai, 1, 0);
        if (duoi != null)
        {
            t.Controls.Add(duoi, 0, 1);
            t.SetColumnSpan(duoi, 2);
        }
        return t;
    }

    public static FlowLayoutPanel ThanhDuoi(params Control[] cs)
    {
        var f = Ngang(cs);
        f.Dock = DockStyle.Fill;
        f.BackColor = Color.White;
        f.Padding = new Padding(12, 8, 12, 8);
        f.Margin = new Padding(0, 0, 16, 0);
        return f;
    }
}
