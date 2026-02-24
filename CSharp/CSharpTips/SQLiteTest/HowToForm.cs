using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Windows.Forms;
using System.Data.SQLite;
using System.IO;
using SQLiteTest.TableModel;

namespace SQLiteTest
{
    public partial class HowToForm : Form
    {
        private const string DB_FILE_NAME = @"TestDB.db";
        // 以下はインメモリなDBになるはずだが、DB作成後のINSERT時にテーブルがないエラーとなってしまう
        //private const string DB_FILE_NAME = ":memory:";

        public HowToForm()
        {
            InitializeComponent();
        }

        private void Form1_Load(object sender, EventArgs e)
        {
            this.tableNameTextBox.Text = "STORE";
        }

        private void createButton_Click(object sender, EventArgs e)
        {
            try
            {
                DBAccess db = new DBAccess(DB_FILE_NAME);
                resultLabel.Text = db.CreateTable().ToString();
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }

        private void insertButton_Click(object sender, EventArgs e)
        {
            try
            {
                int cnt = 0;
                byte[] btArray1 = Encoding.Unicode.GetBytes("ABC"); ;
                byte[] btArray2 = Encoding.Unicode.GetBytes("こんにちは"); ;
                DBAccess db = new DBAccess(DB_FILE_NAME);

                Member m1 = new Member(1, "山田", 20, "S01", true);
                cnt += db.InsertMemeber(m1);
                Member m2 = new Member(2, "佐藤", 30, "S02", false);
                cnt += db.InsertMemeber(m2);
                Store s1 = new Store("S01", "金山店", DateTime.Now, 100, 1.23, btArray1);
                cnt += db.InsertStore(s1);
                Store s2 = new Store("S02", "栄店", DateTime.Today, 200, -1.23, btArray2);
                cnt += db.InsertStore(s2);

                resultLabel.Text = cnt.ToString();
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }

        private void updateButton_Click(object sender, EventArgs e)
        {
            try
            {
                int cnt = 0;
                DBAccess db = new DBAccess(DB_FILE_NAME);

                Member m1 = new Member(1, "やまだ", 200, "S02", false);
                cnt += db.UpdateMemeber(m1);

                resultLabel.Text = cnt.ToString();
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }

        private void deleteButton_Click(object sender, EventArgs e)
        {
            int cnt = 0;

            try
            {
                DBAccess db = new DBAccess(DB_FILE_NAME);
                cnt += db.DeleteMemeber(2);

                resultLabel.Text = cnt.ToString();
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }

        private void deleteAllbutton_Click(object sender, EventArgs e)
        {
            int cnt = 0;

            try
            {
                DBAccess db = new DBAccess(DB_FILE_NAME);
                cnt += db.DeleteRecord("MEMBER");
                cnt += db.DeleteRecord("STORE");

                resultLabel.Text = cnt.ToString();
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }

        private void selectButton_Click(object sender, EventArgs e)
        {
            try
            {
                DBAccess db = new DBAccess(DB_FILE_NAME);

                DataTable tbl = db.SelectTableData("MEMBER");

                this.dataGridView1.DataSource = tbl;

            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }

        private void selectTargetButton_Click(object sender, EventArgs e)
        {
            try
            {
                DBAccess db = new DBAccess(DB_FILE_NAME);

                DataTable tbl = db.SelectTableData(this.tableNameTextBox.Text);

                // BLOB_TEMPがあるとグリッドのエラーが発生するので、とりあえず削除しておく
                tbl.Columns.RemoveAt(5);

                this.dataGridView2.DataSource = tbl;
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }

        private void toMemoryButton_Click(object sender, EventArgs e)
        {
            try
            {
                ImportTest db = new ImportTest();

                db.Import();
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }
    }
}
