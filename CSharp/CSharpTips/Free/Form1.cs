using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Windows.Forms;
using Microsoft.Win32;
using System.Text.RegularExpressions;

namespace Free
{
    public partial class Form1 : Form
    {
        #region 定数

        /// <summary>
        /// ログレベル
        /// </summary>
        public enum LogLevel
        {
            /// <summary>
            /// 冗長
            /// </summary>
            Verbose = 0,
            /// <summary>
            /// デバッグ
            /// </summary>
            Debug,
            /// <summary>
            /// 情報
            /// </summary>
            Info,
            /// <summary>
            /// 警告
            /// </summary>
            Warn,
            /// <summary>
            /// エラー
            /// </summary>
            Error,
            /// <summary>
            /// アサート
            /// </summary>
            Assert
        }

        #endregion
        /// <summary>
        /// ログファイルパス
        /// </summary>
        public static string LogFilePath { get; set; }

        /// <summary>
        /// ログレベル
        /// </summary>
        public static LogLevel Level { get; set; }

        /// <summary>
        /// タグフィルター
        /// </summary>
        /// <remarks>
        /// カンマ区切りで指定されたタグのログメッセージのみを出力するためのフィルターです。
        /// フィルター指定しない場合は、nullもしくはブランクを指定してください。
        /// </remarks>
        public static string TagFilter { get; set; }


        public Form1()
        {
            InitializeComponent();
        }

        private void button1_Click(object sender, EventArgs e)
        {
            RegistryKey key = Registry.CurrentUser.OpenSubKey(@"SOFTWARE\WOW6432Node\Edgecross Consortium\BasicSoftware\Real-timeFlowDesigner\MainFrame\Language");

            //[ キーから相対ファイルパスを取得する ]
            try
            {
                string val = (string)key.GetValue("CultureName");
                MessageBox.Show(val);

            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }

        }

        private void button2_Click(object sender, EventArgs e)
        {
            MessageBox.Show("TEST","1",MessageBoxButtons.OK,MessageBoxIcon.Information);
        }

        private void button3_Click(object sender, EventArgs e)
        {
            WriteLanguageInfo();
        }

        /// <summary>
        /// //言語情報をレジストリに書き込む
        /// </summary>
        /// <create>2017/10/20 NAS M.Akao</create>
        /// <update>
        /// </update>
        public void WriteLanguageInfo()
        {
            string LanguageInfoRegistoryKey = @"SOFTWARE\WOW6432Node\Edgecross Consortium\BasicSoftware\Real-timeFlowDesigner\MainFrame\Language";
            string LanguageInfoRegistoryValue = "CultureName";

            //[ キーを指定してレジストリを開く ]
            RegistryKey languageInfoKey = Registry.CurrentUser.CreateSubKey(LanguageInfoRegistoryKey);

            try
            {
                languageInfoKey.SetValue(LanguageInfoRegistoryValue, "ja-JP", RegistryValueKind.String);
                languageInfoKey.SetValue(LanguageInfoRegistoryValue, "en-US", RegistryValueKind.String);
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
                //[[ レジストリキーが開いている場合は閉じる ]]
                if(languageInfoKey != null)
                {
                    languageInfoKey.Close();
                }
            }
        }

        private void button4_Click(object sender, EventArgs e)
        {
            //Console.WriteLine(GetDefaultValue(Definition.DataType.BOOL, "true"));
            //Console.WriteLine(GetDefaultValue(Definition.DataType.BOOL, "false"));
            //Console.WriteLine(GetDefaultValue(Definition.DataType.BOOL, "0"));
            //Console.WriteLine(GetDefaultValue(Definition.DataType.BOOL, "1"));

            //Console.WriteLine(GetDefaultValue(Definition.DataType.INT, "-32768"));
            //Console.WriteLine(GetDefaultValue(Definition.DataType.INT, "32767"));
            //Console.WriteLine(GetDefaultValue(Definition.DataType.INT, "-32769"));
            //Console.WriteLine(GetDefaultValue(Definition.DataType.INT, "32768"));

            //Console.WriteLine(GetDefaultValue(Definition.DataType.UINT, "0"));
            //Console.WriteLine(GetDefaultValue(Definition.DataType.UINT, "65535"));
            //Console.WriteLine(GetDefaultValue(Definition.DataType.UINT, "-1"));
            //Console.WriteLine(GetDefaultValue(Definition.DataType.UINT, "65536"));
        }


        /// <summary>
        /// 値の範囲チェック
        /// </summary>
        /// <param name="dataType">データ型</param>
        /// <param name="value">値</param>
        /// <returns>範囲内ならtrue, 範囲外ならfalse</returns>
        /// <remarks>指定のデータ型の値が規定の範囲内かどうかを判定</remarks>
        public static bool CheckValueLimit(Definition.DataType dataType, string value)
        {
            switch(dataType)
            {
                // 整数型
                case Definition.DataType.BOOL:
                    bool boolRes;
                    return bool.TryParse(value, out boolRes);
                case Definition.DataType.INT:
                    Int16 int16Res;
                    return Int16.TryParse(value, out int16Res);
                case Definition.DataType.UINT:
                    UInt16 uint16Res;
                    return UInt16.TryParse(value, out uint16Res);
                case Definition.DataType.DINT:
                    Int32 int32Res;
                    return Int32.TryParse(value, out int32Res);
                case Definition.DataType.UDINT:
                    UInt32 uint32Res;
                    return UInt32.TryParse(value, out uint32Res);
                case Definition.DataType.LINT:
                    Int64 int64Res;
                    return Int64.TryParse(value, out int64Res);
                case Definition.DataType.ULINT:
                    UInt64 uint64Res;
                    return UInt64.TryParse(value, out uint64Res);
                // 実数型
                case Definition.DataType.REAL:
                    float floatRes;
                    return float.TryParse(value, out floatRes);
                case Definition.DataType.LREAL:
                    double doubleRes;
                    return double.TryParse(value, out doubleRes);
                // 文字列型
                default:
                    return true;
            }
        }

        private void button5_Click(object sender, EventArgs e)
        {
            //string ValueValidCharacterRegularExpression = "[-+0-9]";
            //string ValueValidCharacterRegularExpression2 = "[^-+0-9]";

            //bool res1 = Regex.IsMatch("3a", ValueValidCharacterRegularExpression2, RegexOptions.IgnoreCase);
            //bool res2 = Regex.IsMatch("3", ValueValidCharacterRegularExpression2, RegexOptions.IgnoreCase);
            //bool res3 = Regex.IsMatch("a", ValueValidCharacterRegularExpression2, RegexOptions.IgnoreCase);
            //bool res4 = Regex.IsMatch("ab", ValueValidCharacterRegularExpression2, RegexOptions.IgnoreCase);
            //bool res5 = Regex.IsMatch("-12", ValueValidCharacterRegularExpression2, RegexOptions.IgnoreCase);

            // 使用可能文字
            Console.WriteLine(CheckValueValidCharacter("a"));
            Console.WriteLine(CheckValueValidCharacter("ab"));
            Console.WriteLine(CheckValueValidCharacter("1ab"));
            Console.WriteLine(CheckValueValidCharacter("ab+"));
            Console.WriteLine(CheckValueValidCharacter("1"));
            Console.WriteLine(CheckValueValidCharacter("-12"));
            Console.WriteLine(CheckValueValidCharacter("12+"));
            Console.WriteLine(CheckValueValidCharacter("1+2"));

            // 代入可能かどうか
            double d1 = Convert.ToDouble(long.MaxValue);
            double d2 = Convert.ToDouble(ulong.MaxValue);
            double d3 = Convert.ToDouble(long.MinValue);
            double d4 = Convert.ToDouble(ulong.MinValue);

            double val;
            bool parsed = double.TryParse("-1.79769313486232E308", out val);

            //[[ double型に変換不可の場合 ]]
            if(false == parsed)
            {
                //throw new ArgumentException();
            }

            try
            {
                double d = Convert.ToDouble("a");
                //double d2 = Convert.ToDouble("1.79769313486232E308");
            }
            catch(OverflowException ex)
            {
                Console.WriteLine(ex.Message);
            }
            catch(Exception ex)
            {
                Console.WriteLine(ex.Message);
            }

        }

        public virtual bool CheckValueValidCharacter(string value)
        {
            //string ValueValidCharacterRegularExpression = "[^-+0-9]";
            //string ValueValidCharacterRegularExpression = "^[-+]?[0-9]+$";
            string ValueValidCharacterRegularExpression = "^[-+0-9]+$";
            return Regex.IsMatch(value.ToString(), ValueValidCharacterRegularExpression, RegexOptions.IgnoreCase);
        }

    }

    /// <summary>
    /// 定義クラス
    /// </summary>
    public class Definition
    {
        /// <summary>
        /// データ型
        /// </summary>
        public enum DataType : int
        {
            NONE = 0,
            BOOL,
            INT,
            UINT,
            DINT,
            UDINT,
            LINT,
            ULINT,
            REAL,
            LREAL,
            STRING,
            WSTRING
        }
    }

}
