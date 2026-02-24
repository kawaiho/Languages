using System;

namespace Pevewap.Core.Const
{
    /// <summary>
    /// システム定数
    /// </summary>
    public static partial class SystemConst
    {

        /// <summary>
        /// SQL　定型文字列
        /// </summary>
        public static class SQL_FORMAT
        {
            /// <summary>
            /// 現在日付
            /// </summary>
            public const string NOWDATE = "TRUNC(SYSDATE)";
            /// <summary>
            /// 現在日付(文字列)
            /// </summary>
            public const string NOWDATE_CHAR = "TO_CHAR(SYSDATE, 'YYYYMMDD')";
            /// <summary>
            /// 現在時刻(文字列)
            /// </summary>
            public const string NOWTIME_CHAR = "TO_CHAR(SYSDATE, 'HH24MISS')";
            /// <summary>
            /// 現在日時(文字列)
            /// </summary>
            public const string NOW_CHAR = "TO_CHAR(SYSDATE, 'YYYY/MM/DD HH24:MI:SS')";
        }

        /// <summary>
        /// .NET 書式文字列
        /// </summary>
        public static class MS_FORMAT
        {
            /// <summary>
            /// 日付書式
            /// </summary>
            public const string DATE = "yyyy/MM/dd";
            /// <summary>
            /// タイムスタンプ日付書式
            /// </summary>
            public const string LOCK_DATE = "yyyy/MM/dd";
            /// <summary>
            /// タイムスタンプ時刻書式
            /// </summary>
            public const string LOCK_TIME = "HHmmss";
            /// <summary>
            /// タイムスタンプ日時書式
            /// </summary>
            public const string LOCK_DATETIME = "yyyyMMddHHmmss";
        }


    }
}
