using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Windows.Forms;

namespace GenericsMethod
{
    // 機能　：ジェネリック
    // 使い所：型だけ違って、処理の内容が同じものを作る時に使う。


    public partial class Form1 : Form
    {
        public Form1()
        {
            InitializeComponent();
        }

        private void button1_Click(object sender, EventArgs e)
        {
            ShowValue("sender", sender);
            ShowValue("e", e);
            ShowValue("A", 'A');
            ShowValue("あ", "あ");
            ShowValue("1", 1);
            ShowValue("2147483647", 2147483647);
            ShowValue("9223372036854775807", 9223372036854775807);
            ShowValue("-1.23", -1.23);
            ShowValue("false", false);
        }

        private void ShowValue<T>(string key, T value)
        {
            Console.WriteLine(string.Format("{0} = {1}, type = {2}", key.PadRight(20, ' '), value, value.GetType()));
        }

        private void button2_Click(object sender, EventArgs e)
        {
            Range<short> baseRng1 = new Range<short>(1, 3);
            Range<int> baseRng2 = new Range<int>(1, 12345678);

            Console.WriteLine("baseRng1");
            Console.WriteLine(string.Format("LowerBound = {0}, UpperBound = {1}", baseRng1.LowerBound, baseRng1.UpperBound));
            Console.WriteLine(string.Format("IsWithin = {0}", baseRng1.IsWithin(1)));
            Console.WriteLine(string.Format("IsWithin = {0}", baseRng1.IsWithin(4)));

            Console.WriteLine("baseRng2");
            Console.WriteLine(string.Format("LowerBound = {0}, UpperBound = {1}", baseRng2.LowerBound, baseRng2.UpperBound));
            Console.WriteLine(string.Format("IsWithin = {0}", baseRng2.IsWithin(1)));
            Console.WriteLine(string.Format("IsWithin = {0}", baseRng2.IsWithin(123456789)));

            Console.WriteLine("longRng1");
            LongRange longRng1 = new LongRange(1, 123456789012345);
            Console.WriteLine(string.Format("LowerBound = {0}, UpperBound = {1}", longRng1.LowerBound, longRng1.UpperBound));
            Console.WriteLine(string.Format("IsWithin = {0}", longRng1.IsWithin(1)));
            Console.WriteLine(string.Format("IsWithin = {0}", longRng1.IsWithin(1234567890123456)));
        }

        private void dataGridView1_CellContentClick(object sender, DataGridViewCellEventArgs e)
        {

        }
    }


    /// <summary>
    /// 範囲クラス
    /// </summary>
    /// <typeparam name="T"></typeparam>
    public class Range<T> where T : IComparable<T>
    {
        /// <summary>
        /// 下限値
        /// </summary>
        public T LowerBound { get; private set; }

        /// <summary>
        /// 上限値
        /// </summary>
        public T UpperBound { get; private set; }

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="lowerBound">下限値</param>
        /// <param name="upperBound">上限値</param>
        public Range(T lowerBound, T upperBound)
        {
            LowerBound = lowerBound;
            UpperBound = upperBound;
        }

        /// <summary>
        /// 範囲内であるかの判定
        /// </summary>
        /// <param name="value">値</param>
        /// <returns>true:範囲内、false:範囲外</returns>
        internal virtual bool IsWithin(T value)
        {
            var lower = (LowerBound.CompareTo(value) <= 0);
            var upper = (UpperBound.CompareTo(value) >= 0);
            return (lower && upper);
        }
    }

    /// <summary>
    /// 範囲クラス(long型)
    /// </summary>
    public class LongRange : Range<long>
    {
        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="lowerBound">下限値</param>
        /// <param name="upperBound">上限値</param>
        public LongRange(long lowerBound, long upperBound)
            : base(lowerBound, upperBound)
        {
        }
    }

}
