using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace InterfaceTest
{
    class Program
    {
        static void Main(string[] args)
        {
            View vw = new View();
            int time = int.Parse(vw.nowTime.ToString("hh"));

            if(time >= 6 && time < 12)
            {
                vw.Morning();
            }
            else if(time >= 12 && time < 18)
            {
                vw.Hello();
            }
            else
            {
                vw.Night();
            }

            Console.ReadKey();
        }
    }
}
