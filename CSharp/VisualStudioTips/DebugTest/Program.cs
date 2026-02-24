using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace DebugTest
{
    class Program
    {
        static void Main(string[] args)
        {
            var dayDates = new[]
            {
                new {Day = new DateTime(2019, 1, 1), Value = "元旦1"},
                new {Day = new DateTime(2019, 1, 1), Value = "元旦2"},
                new {Day = new DateTime(2019, 5, 5), Value = "こどもの日1"},
                new {Day = new DateTime(2019, 5, 5), Value = "こどもの日2"},
                new {Day = new DateTime(2019, 5, 5), Value = "こどもの日3"}
            };

            var day = new DateTime(1, 1, 1);
            var count = 0;

            foreach(var data in dayDates)
            {
                if(data.Day != day)
                {
                    WriteLog(day, count);
                    day = data.Day;
                    count = 0;
                }
                count++;
            }

            Console.WriteLine();

            //string foo = null;
            //foo.ToString();

        }

        private static void WriteLog(DateTime day, int count)
        {
            Console.WriteLine("{0}は{1}件です。", day.ToString("yyyy/MM/dd"), count);
        }
    }
}
