using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Windows.Forms;

namespace LambdaTest
{
    /// <summary>
    /// ラムダ式
    /// </summary>
    /// <remarks>
    /// リストを使ったループ処理をシンプルな書き方で実行可能
    /// </remarks>
    public partial class Form1 : Form
    {
        private List<string> targetList = new List<string> {
               "Tokyo", "New Delhi", "Bangkok", "London", "Paris", "Berlin", "Canberra", "Hong Kong",
            };

        public Form1()
        {
            InitializeComponent();
        }

        private void button1_Click(object sender, EventArgs e)
        {
            ExistsSample();
            FindSample();
            FindIndexSample();
            FindAllSample();
            RemoveAllSample();
            ForEachSample();
            ConvertAllSample();
            MyTest();
        }

        /// <summary>
        /// 条件に合う要素が存在するかどうか
        /// </summary>
        private void ExistsSample()
        {
            Console.WriteLine("【ExistsSample】");

            // 従来のやり方
            foreach(string item in targetList)
            {
                if(item[0] == 'H')
                {
                    Console.WriteLine(true);
                    break;
                }
            }

            // ラムダ式
            var exists = targetList.Exists(a => a[0] == 'H');
            Console.WriteLine(exists);
        }

        /// <summary>
        /// 条件に合う最初の要素を抽出
        /// </summary>
        private void FindSample()
        {
            Console.WriteLine("【FindSample】");
            var name = targetList.Find(s => s.Length == 6);
            Console.WriteLine(name);
            Console.WriteLine();
        }

        /// <summary>
        /// 条件に合う要素のインデックスを抽出
        /// </summary>
        public void FindIndexSample()
        {
            Console.WriteLine("【FindIndexSample】");
            int index = targetList.FindIndex(s => s == "Berlin");
            Console.WriteLine(index);
            Console.WriteLine();
        }

        /// <summary>
        /// 条件に合う全てのアイテムを抽出
        /// </summary>
        private void FindAllSample()
        {
            Console.WriteLine("【FindAllSample】");
            var names = targetList.FindAll(s => s.Length <= 5);
            foreach(var s in names)
                Console.WriteLine(s);
            Console.WriteLine();
        }

        /// <summary>
        /// 条件に合う全ての要素を削除
        /// </summary>
        private void RemoveAllSample()
        {
            Console.WriteLine("【RemoveAllSample】");
            var removedCount = targetList.RemoveAll(s => s.Contains("on"));
            Console.WriteLine("{0} {1}", removedCount, targetList.Count);
            Console.WriteLine();
        }

        /// <summary>
        /// 全ての要素に対して処理を実行（戻り値なし）
        /// </summary>
        private void ForEachSample()
        {
            Console.WriteLine("【ForEachSample】");

            // 従来のやり方
            foreach(var s in targetList)
                Console.WriteLine(s);

            // ラムダ式
            targetList.ForEach(s => Console.WriteLine(s));

            Console.WriteLine();
        }

        /// <summary>
        /// 全ての要素に対して処理を実行（戻り値あり）
        /// </summary>
        private void ConvertAllSample()
        {
            Console.WriteLine("【ConvertAllSample】");
            var lowerList = targetList.ConvertAll(s => s.ToLower());
            lowerList.ForEach(s => Console.WriteLine(s));
            Console.WriteLine();
        }

        /// <summary>
        /// ラムダ式を連続で実行
        /// </summary>
        public void MyTest()
        {
            Console.WriteLine("【MyTest】");
            var names = targetList.FindAll(s => s.Length <= 5).ConvertAll( s => s.ToLower());
            foreach(var s in names)
                Console.WriteLine(s);
            Console.WriteLine();
        }





        private void button2_Click(object sender, EventArgs e)
        {
            WhereSample();
            WhereSelectSample();
            SelectSample();
            DeferredSample();
            ImmediateQuery();
        }


        /// <summary>
        /// LINQのWhere = FindAll
        /// </summary>
        private void WhereSample()
        {
            Console.WriteLine("【WhereSample】");
            var names = new List<string> {
                "Tokyo", "New Delhi", "Bangkok", "London", "Paris", "Berlin", "Canberra", "Hong Kong",
            };
            // = FindAll
            IEnumerable<string> query = names.Where(s => s.Length <= 5);
            foreach(string s in query)
                Console.WriteLine(s);
            Console.WriteLine();
        }

        /// <summary>
        /// WhereとSelectの連続処理
        /// </summary>
        private void WhereSelectSample()
        {
            Console.WriteLine("【WhereSelectSample】");
            var names = new List<string> {
                "Tokyo", "New Delhi", "Bangkok", "London", "Paris", "Berlin", "Canberra", "Hong Kong",
            };
            // = FindAll & ConvertAll
            var query = names.Where(s => s.Length <= 5).Select(s => s.ToLower());
            query.ToList<string>().ForEach(s => Console.WriteLine(s));
            Console.WriteLine();
        }

        /// <summary>
        /// LINQのSelect = ConvertAll
        /// </summary>
        private void SelectSample()
        {
            Console.WriteLine("【SelectSample】");
            var names = new List<string> {
                "Tokyo", "New Delhi", "Bangkok", "London", "Paris", "Berlin", "Canberra", "Hong Kong",
            };
            var query = names.Select(s => s + ":" + s.Length);
            query.ToList<string>().ForEach(s => Console.WriteLine(s));
            Console.WriteLine();
        }

        /// <summary>
        /// 抽出した値は参照渡しであることを確認
        /// </summary>
        private void DeferredSample()
        {
            Console.WriteLine("【DeferredSample】");
            string[] names = {
                "Tokyo", "New Delhi", "Bangkok", "London", "Paris", "Berlin", "Canberra"  };
            var query = names.Where(s => s.Length <= 5);
            query.ToList<string>().ForEach(s => Console.WriteLine(s));
            Console.WriteLine("------");

            names[0] = "東京";
            names[4] = "パリ";
            query.ToList<string>().ForEach(s => Console.WriteLine(s));
            Console.WriteLine();
        }

        /// <summary>
        /// 抽出した値をToArrayすると値渡しとなることを確認
        /// </summary>
        private void ImmediateQuery()
        {
            Console.WriteLine("【ImmediateQuery】");
            string[] names = {
              "Tokyo", "New Delhi", "Bangkok", "London", "Paris", "Berlin", "Canberra"  };
            var query = names.Where(s => s.Length <= 5).ToArray();
            query.ToList<string>().ForEach(s => Console.WriteLine(s));
            Console.WriteLine("------");

            names[0] = "東京";
            query.ToList<string>().ForEach(s => Console.WriteLine(s));
            Console.WriteLine();
        }

    }
}
