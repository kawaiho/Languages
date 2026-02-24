using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;

namespace InterfaceTest
{
    interface IMessage
    {
        void Hello();
        void Morning();
        void Night();
    }


    interface IMessageBK
    {
        void Hello(DateTime time);
        void Morning(DateTime time);
        void Night(DateTime time);
    }
}
