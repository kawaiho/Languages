using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace SQLiteTest.TableModel
{
    public class Member
    {
        public Member(int no, string name, int age, string storeCd, bool flag)
        {
            No = no;
            Name = name;
            Age = age;
            StoreCd = storeCd;
            Flag = flag;
        }

        public Member()
        {
        }

        public long No { get; set; }
        public string Name { get; set; }
        public long Age { get; set; }
        public string StoreCd { get; set; }
        public bool Flag { get; set; }
    }
}
