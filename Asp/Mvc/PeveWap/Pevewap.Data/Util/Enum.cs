#region Imports

using System;

#endregion

namespace Tisviz.Core.Util
{

    /// <summary>
    /// 検索条件種別
    /// </summary>
    public enum QueryType
    {
        Equal = 1,            // ＝
        NotEqual = 2,         // ≠
        Greater = 3,          // ＞
        EqualOrGreater = 4,   // ≧
        Lesser = 5,           // ＜
        EqualOrLesser = 6,    // ≦
        FromTo = 7,           // ～
        PartialMatch = 8,     // ＊
        StartsWith = 9        // L
    }

    /// <summary>
    /// メッセージタイプ
    /// </summary>
    public enum MsgType
    {
        I, // INFO
        W, // WARNING
        E, // ERROR
        Q  // QUESTION
    }
    
}
