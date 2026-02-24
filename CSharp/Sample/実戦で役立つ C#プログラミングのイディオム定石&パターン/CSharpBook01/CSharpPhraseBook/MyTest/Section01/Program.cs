using Gushwell.CsBook;
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace Section01
{
    class Program
    {
        static void Main(string[] args)
        {
            SampleCodeRunner.Run();
        }
    }

    [SampleCode("Chapter04Test")]
    class Chapter04Test
    {
        /// <summary>
        /// どれか一つでも満たすかどうか
        /// </summary>
        [ListNo("List 4-49")]
        public void Sample09()
        {
            var ver1 = new AppVersion(5, 3);
            Console.WriteLine(ver1);

            var ver2 = new AppVersion(5, 3, 9);
            Console.WriteLine(ver2);
        }
    }

    // List 4-48 / 49
    class AppVersion
    {
        public int Major { get; set; }
        public int Minor { get; set; }
        public int Build { get; set; }
        public int Revision { get; set; }

        //public AppVersion(int major, int minor)
        //  : this(major, minor, 0, 0)
        //{
        //}

        //public AppVersion(int major, int minor, int revision)
        //  : this(major, minor, revision, 0) {
        //}

        //public AppVersion(int major, int minor, int build, int revision) {
        //    Major = major;
        //    Minor = minor;
        //    Build = build;
        //    Revision = revision;
        //}


        // コメントにした上の３つのコンストラクタは、以下の一つのコンストラクタ定義と同じ。

        public AppVersion(int major, int minor, int build = 0, int revision = 0)
        {
            Major = major;
            Minor = minor;
            Build = build;
            Revision = revision;
        }

        public override string ToString()
        {
            return $"{Major}.{Minor}.{Build}.{Revision}";
        }

    }


    [SampleCode("Chapter05Test")]
    class Chapter05Test
    {
        /// <summary>
        /// どれか一つでも満たすかどうか
        /// </summary>
        [ListNo("List 5-18 ～ List 5-19")]
        public void Any()
        {
            var target = "C# Programming";
            {
                // オリジナル
                //var isExists = target.Any(c => Char.IsLower(c));
                // 省略した書き方
                var isExists = target.Any(Char.IsLower);
                Console.WriteLine(isExists);
            }
            {
                bool isExists = false;
                foreach(char c in target)
                {
                    if(Char.IsLower(c))
                    {
                        isExists = true;
                        break;
                    }
                }
                Console.WriteLine(isExists);
            }
        }

        /// <summary>
        /// すべてが満たしているかどうか
        /// </summary>
        [ListNo("List 5-20 ～ List 5-21")]
        public void All()
        {
            {
                var target = "141421356a";
                var isAllDigits = target.All(c => Char.IsDigit(c));
                Console.WriteLine(isAllDigits);
            }
            {
                string target = "141421356";
                bool isAllDigits = true;
                foreach(char c in target)
                {
                    if(!Char.IsDigit(c))
                    {
                        isAllDigits = false;
                        break;
                    }
                }
                Console.WriteLine(isAllDigits);
            }
        }

        [ListNo("List 5-29")]
        public void Remove()
        {
            var target = "01234ABC567";
            var result = target.Remove(5, 3);
            Console.WriteLine(result);
        }


        [ListNo("List 5-30")]
        public void Insert()
        {
            var target = "01234";
            var result = target.Insert(2, "abc");
            Console.WriteLine(result);
        }

        ///// <summary>
        ///// 文字列の結合
        ///// </summary>
        //[ListNo("List 5-38")]
        //public void Join()
        //{
        //    var languages = new[] { "C#", "Java", "VB", "Ruby", };
        //    var separator = ", ";
        //    var result = String.Join(separator, languages);
        //    Console.WriteLine(result);
        //}

        ///// <summary>
        ///// 文字列の分割
        ///// </summary>
        //[ListNo("List 5-39 ～ List 5-40")]
        //public void Split()
        //{
        //    {
        //        var text = "The quick brown fox jumps over the lazy dog";
        //        string[] words = text.Split(' ');

        //        // オリジナル（一番シンプル）
        //        //words.ToList().ForEach(Console.WriteLine);

        //        // 丁寧に書くと
        //        List<string> list = words.ToList();
        //        list.ForEach( (s) => { Console.WriteLine(s); });
        //    }
        //    Console.WriteLine();

        //    {
        //        var text = "The quick brown fox jumps over the lazy dog.";
        //        var words = text.Split(new[] { ' ', '.' }, // 半角スペースかドットで分割
        //                               StringSplitOptions.RemoveEmptyEntries);
        //        words.ToList().ForEach(Console.WriteLine);
        //    }

        //}

    }

}
