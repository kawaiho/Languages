using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Windows.Forms;

namespace Free
{
    public partial class ImportForm : Form
    {
        public ImportForm()
        {
            InitializeComponent();
        }

        private void ImportForm_Load(object sender, EventArgs e)
        {
            DataTable dt = new DataTable();
            DataRow row;

            // 列定義します。
            dt.Columns.Add("設定名", Type.GetType("System.String"));
            dt.Columns.Add("インポート方法", Type.GetType("System.Int32"));
            dt.Columns.Add("シェル参照数", Type.GetType("System.Int32"));
            dt.Columns.Add("更新方法", Type.GetType("System.String"));

            row = dt.NewRow();
            row["アクセス先機器名"] = "SLMP01";
            row["デザイナ参照数"] = 5;
            row["シェル参照数"] = 3;
            row["更新方法"] = "更新";
            dt.Rows.Add(row);

            row = dt.NewRow();
            row["アクセス先機器名"] = "SLMP02";
            row["デザイナ参照数"] = 0;
            row["シェル参照数"] = 0;
            row["更新方法"] = "更新";
            dt.Rows.Add(row);

            row = dt.NewRow();
            row["アクセス先機器名"] = "CCIEF01";
            row["デザイナ参照数"] = 0;
            row["シェル参照数"] = 0;
            row["更新方法"] = "追加";
            dt.Rows.Add(row);

            row = dt.NewRow();
            row["アクセス先機器名"] = "CCIEC01";
            row["デザイナ参照数"] = 0;
            row["シェル参照数"] = 0;
            row["更新方法"] = "追加";
            dt.Rows.Add(row);

            this.dataGridView1.DataSource = dt;
            this.dataGridView1.Columns[1].DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleRight;
            this.dataGridView1.Columns[2].DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleRight;

        }
    }
}
