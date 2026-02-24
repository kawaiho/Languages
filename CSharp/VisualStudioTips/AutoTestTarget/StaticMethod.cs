using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace AutoTestTarget
{
    public class StaticMethod
    {
        private static string greet(string name)
        {
            return "Hello " + name;
        }

        private static int add(int a, int b)
        {
            return a + b;
        }
    }
}
