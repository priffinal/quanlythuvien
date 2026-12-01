using System.Configuration;
using System.Data;
using Microsoft.Data.SqlClient;

namespace QuanLyThuVien.Data;

public static class Db
{
    static readonly string Cs =
        ConfigurationManager.ConnectionStrings["ThuVien"].ConnectionString;

    public static SqlConnection Open()
    {
        var cn = new SqlConnection(Cs);
        cn.Open();
        return cn;
    }

    // Đọc một câu SELECT có tham số thành DataTable
    public static DataTable Query(string sql, params SqlParameter[] ps)
    {
        using var cn = Open();
        using var cmd = new SqlCommand(sql, cn);
        cmd.Parameters.AddRange(ps);
        var dt = new DataTable();
        dt.Load(cmd.ExecuteReader());
        return dt;
    }

    public static SqlCommand Proc(SqlConnection cn, string name)
        => new SqlCommand(name, cn) { CommandType = CommandType.StoredProcedure };
}
