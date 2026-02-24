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
    public partial class Form2 : Form
    {
        public Form2()
        {
            InitializeComponent();

            //int[] intarr = { 1, 2, 3, 4 };

            //List<int> intList = new List<int>();
            //intList.Add(1);

            //this.dataGridView1.DataSource = intList;
            //this.dataGridView1.DataSource = intarr;

            ////DataGridViewRow r1 = new DataGridViewRow();
            ////r1.SetValues("1");
            ////this.dataGridView1.Rows.Add(r1);
            ////this.dataGridView1.Rows.Add(new DataGridViewRow());


            //DataTable dt = new DataTable();
            //DataRow r1 = new DataRow(1);

            //dt.Rows.Add(1);
            //dt.Rows.Add(2);
            //this.dataGridView1.DataSource = dt;





            DataTable dt = new DataTable();

            // 3列定義します。
            dt.Columns.Add("デザイナ参照数", Type.GetType("System.Int32"));
            dt.Columns.Add("シェル参照数", Type.GetType("System.Int32"));

            System.Random r = new System.Random(1000);

            // 4行追加します。
            for(int i = 0; i < 8; i++)
            {
                DataRow row = dt.NewRow();
                row["デザイナ参照数"] = r.Next(30);
                row["シェル参照数"] = r.Next(30);
                dt.Rows.Add(row);
            }

            dt.Rows.Add(dt.NewRow());
            dt.Rows.Add(dt.NewRow());
            dt.Rows.Add(dt.NewRow());
            dt.Rows.Add(dt.NewRow());
            dt.Rows.Add(dt.NewRow());
            dt.Rows.Add(dt.NewRow());
            dt.Rows.Add(dt.NewRow());
            dt.Rows.Add(dt.NewRow());

            dt.TableName = "Table1";
            this.dataGridView1.DataSource = dt;
            this.dataGridView1.Columns[0].DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleRight;
            this.dataGridView1.Columns[1].DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleRight;
        }
    }
}
