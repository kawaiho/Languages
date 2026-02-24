using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace InterfaceTest
{
    //インターフェースを実装するクラス
    class View : IMessage
    {
        public DateTime nowTime { get; }

        public View()
        {
            nowTime = DateTime.Now;
        }

        public void Hello()
        {
            Console.WriteLine("こんにちは");
            Console.WriteLine("今の時間は" + nowTime + "です");
        }

        public void Morning()
        {
            Console.WriteLine("おはよう");
            Console.WriteLine("今の時間は" + nowTime + "です");
        }

        public void Night()
        {
            Console.WriteLine("こんばんは");
            Console.WriteLine("今の時間は" + nowTime + "です");
        }
    }
}
