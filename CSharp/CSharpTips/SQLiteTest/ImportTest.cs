using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Data.SQLite;
using System.IO;
using SQLiteTest.TableModel;
using System.Data;

namespace SQLiteTest
{
    /// <summary>
    /// インポートテスト
    /// </summary>
    public class ImportTest
    {
        public string DBFileName { get; set; }

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="dbFileName">データベースファイル名</param>
        public ImportTest()
        {
        }

        /// <summary>
        /// DBを作成します
        /// </summary>
        /// <returns></returns>
        /// <remarks>DBファイルがない場合は作成します</remarks>
        public int CreateDB(string dbFileName)
        {
            int cmdRes = 0;
            StringBuilder sb = new StringBuilder();
            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + dbFileName))
            {
                // DBをオープン
                // ⇒該当のDBが存在しない場合、このタイミングで作成される
                connection.Open();

                // トランザクションを張る
                using(var transaction = connection.BeginTransaction())
                {
                    using(SQLiteCommand cmd = connection.CreateCommand())
                    {
                        //テーブル削除
                        sb.Clear();
                        sb.Append(" DROP TABLE IF EXISTS [MEMBER]");
                        cmd.CommandText = sb.ToString();
                        cmdRes = cmd.ExecuteNonQuery();
                        Console.WriteLine(cmdRes);

                        sb.Clear();
                        sb.Append(" DROP TABLE IF EXISTS [STORE]");
                        cmd.CommandText = sb.ToString();
                        cmdRes = cmd.ExecuteNonQuery();
                        Console.WriteLine(cmdRes);

                        //MEMBERテーブル作成
                        sb.Clear();
                        sb.Append(" CREATE TABLE [MEMBER] (");
                        sb.Append(" [NO] INTEGER NOT NULL DEFAULT '0' UNIQUE,");
                        sb.Append(" [NAME] TEXT NOT NULL,");
                        sb.Append(" [AGE] INTEGER NOT NULL DEFAULT '0',");
                        sb.Append(" [STORE_CD] TEXT,");
                        sb.Append(" [FLAG] BOOLEAN NOT NULL DEFAULT 'TRUE',");
                        sb.Append(" PRIMARY KEY([NO])");
                        sb.Append(" )");

                        cmd.CommandText = sb.ToString();
                        cmdRes = cmd.ExecuteNonQuery();
                        Console.WriteLine(cmdRes);

                        //STOREテーブル作成
                        sb.Clear();
                        sb.Append(" CREATE TABLE [STORE] (");
                        sb.Append(" [STORE_CD] VARCHAR(10) NOT NULL UNIQUE,");
                        sb.Append(" [STORE_NAME] VARCHAR(30),");
                        sb.Append(" [OPEN_DATE] DATETIME,");
                        sb.Append(" [NUM_TEMP] NUMERIC,");
                        sb.Append(" [REAL_TEMP] REAL,");
                        sb.Append(" [BLOB_TEMP] BLOB,");
                        sb.Append(" PRIMARY KEY([STORE_CD])");
                        sb.Append(" )");

                        cmd.CommandText = sb.ToString();
                        cmdRes = cmd.ExecuteNonQuery();
                        Console.WriteLine(cmdRes);
                    }
                    // コミット
                    transaction.Commit();
                }
                connection.Close();
            }

            return cmdRes;
        }

        public void Import()
        {
            int cnt = 0;
            string currentDB = "Current.db";
            string importDB = "Import.db";
            string newDB = "New.db";
            DataTable curTbl = new DataTable();
            DataTable impTbl = new DataTable();
            List<Member> curList = new List<Member>();
            List<Member> impList = new List<Member>();
            List<Member> newList = new List<Member>();
            string tableName = "MEMBER";
            long nowMaxNo = 0;

            // --------------------------------------------
            // 現ＤＢ作成
            // --------------------------------------------
            CreateDB(currentDB);

            DBFileName = currentDB;
            Member m1 = new Member(1, "山田", 20, "S01", true);
            cnt += InsertMemeber(m1);
            Member m2 = new Member(2, "佐藤", 30, "S02", false);
            cnt += InsertMemeber(m2);
            Member m3 = new Member(3, "田中", 40, "S03", false);
            cnt += InsertMemeber(m3);

            // --------------------------------------------
            // インポートＤＢ作成
            // --------------------------------------------
            CreateDB(importDB);
            DBFileName = importDB;
            Member m4 = new Member(1, "やまだ", 20, "S04", true);
            cnt += InsertMemeber(m4);
            Member m5 = new Member(2, "佐藤", 30, "S02", false);
            cnt += InsertMemeber(m5);
            Member m6 = new Member(3, "たなか", 40, "S06", false);
            cnt += InsertMemeber(m6);

            SQLiteConnection memCurCon = new SQLiteConnection("Data Source=:memory:");
            memCurCon.Open();

            // --------------------------------------------
            // 現ＤＢを読み込む
            // --------------------------------------------
            using(SQLiteConnection import = new SQLiteConnection("Data Source=" + currentDB))
            {
                // [ 3.1. インポート元を開く ]
                import.Open();
                // [ 3.2. インポート元からインメモリへコピー ]
                import.BackupDatabase(memCurCon, "main", "main", -1, null, -1);
                // [ 3.3. インポート元をクローズする ]
                import.Close();
            }

            using(SQLiteCommand cmd = memCurCon.CreateCommand())
            {
                //SQL文
                string sql = "SELECT * FROM " + tableName;

                //実行
                cmd.CommandText = sql;

                using(var reader = cmd.ExecuteReader())
                {
                    //DataReaderをDataTableに読み込む。
                    curTbl.Load(reader);
                }

                Member member;
                for(var i = 0;i< curTbl.Rows.Count; i++)
                {
                    member = new Member();
                    member.No = (Int64)curTbl.Rows[i]["No"];
                    member.Name = curTbl.Rows[i]["Name"].ToString();
                    member.Age = (Int64)curTbl.Rows[i]["Age"];
                    member.StoreCd = curTbl.Rows[i]["Store_Cd"].ToString();
                    member.Flag = (bool)curTbl.Rows[i]["Flag"];

                    if(member.No>nowMaxNo)
                    {
                        nowMaxNo = member.No;
                    }
                    curList.Add(member);
                }
            }

            // --------------------------------------------
            // インポートＤＢを読み込む
            // --------------------------------------------
            SQLiteConnection memImpCon = new SQLiteConnection("Data Source=:memory:");
            memImpCon.Open();

            // インポート処理
            using(SQLiteConnection import = new SQLiteConnection("Data Source=" + importDB))
            {
                // [ 3.1. インポート元を開く ]
                import.Open();
                // [ 3.2. インポート元からインメモリへコピー ]
                import.BackupDatabase(memImpCon, "main", "main", -1, null, -1);
                // [ 3.3. インポート元をクローズする ]
                import.Close();
            }

            using(SQLiteCommand cmd = memImpCon.CreateCommand())
            {
                //SQL文
                string sql = "SELECT * FROM " + tableName;

                //実行
                cmd.CommandText = sql;

                using(var reader = cmd.ExecuteReader())
                {
                    //DataReaderをDataTableに読み込む。
                    impTbl.Load(reader);
                }

                Member member;
                for(var i = 0; i < impTbl.Rows.Count; i++)
                {
                    member = new Member();
                    member.No = (Int64)impTbl.Rows[i]["No"];
                    member.Name = impTbl.Rows[i]["Name"].ToString();
                    member.Age = (Int64)impTbl.Rows[i]["Age"];
                    member.StoreCd = impTbl.Rows[i]["Store_Cd"].ToString();
                    member.Flag = (bool)impTbl.Rows[i]["Flag"];

                    impList.Add(member);
                }
            }

            // --------------------------------------------
            // 新ＤＢ作成
            // --------------------------------------------
            CreateDB(newDB);

            // 新ＤＢリストを編集
            newList = new List<Member>(curList);
            bool next = false;

            foreach(Member impMem in impList)
            {
                foreach(Member newMem in newList)
                {
                    if(impMem.Name == newMem.Name)
                    {
                        next = true;
                        break;
                    }
                }
                if(!next)
                {
                    nowMaxNo += 1;
                    impMem.No = nowMaxNo;
                    newList.Add(impMem);
                }

                next = false;
            }

            // 新ＤＢリストデータをからＤＢへ挿入
            DBFileName = newDB;
            foreach(Member newMem in newList)
            {
                cnt += InsertMemeber(newMem);
            }

            // --------------------------------------------
            // 後始末
            // --------------------------------------------
            memCurCon.Close();
            memImpCon.Close();
        }

        /// <summary>
        /// メンバーのレコードを作成します
        /// </summary>
        /// <param name="member"></param>
        /// <returns></returns>
        public int InsertMemeber(Member member)
        {
            int cmdRes = 0;

            using(SQLiteConnection connection = new SQLiteConnection("Data Source=" + DBFileName))
            {
                connection.Open();

                // トランザクションを張る
                using(var transaction = connection.BeginTransaction())
                {
                    using(SQLiteCommand cmd = connection.CreateCommand())
                    {
                        //データ追加
                        cmd.CommandText = "INSERT INTO MEMBER(NO, NAME, AGE, STORE_CD, FLAG) VALUES(@NO, @NAME, @AGE, @STORE_CD, @FLAG)";

                        // パラメータセット
                        cmd.Parameters.Add("NO", System.Data.DbType.Int64).Value = member.No;
                        cmd.Parameters.Add("NAME", System.Data.DbType.String).Value = member.Name;
                        cmd.Parameters.Add("AGE", System.Data.DbType.Int64).Value = member.Age;
                        cmd.Parameters.Add("STORE_CD", System.Data.DbType.String).Value = member.StoreCd;
                        cmd.Parameters.Add("FLAG", System.Data.DbType.Boolean).Value = member.Flag;

                        cmdRes = cmd.ExecuteNonQuery();
                    }
                    // コミット
                    transaction.Commit();
                }
                connection.Close();
            }

            return cmdRes;
        }


    }
}
