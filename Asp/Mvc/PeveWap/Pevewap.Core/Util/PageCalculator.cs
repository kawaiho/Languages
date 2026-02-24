using Pevewap.Core.Models;
using System;

namespace Pevewap.Core.Util
{
    /// <summary>
    /// ページング用計算機クラス
    /// </summary>
    public class PageCalculator
    {

        #region フィールド

        /// <summary>全体件数</summary>
        public readonly int TotalCount;

        /// <summary>1ページ当たりの最大行数</summary>
        public readonly int PerPage;

        /// <summary>末尾ページ数</summary>
        public readonly int LastPage;

        /// <summary>現在ページ数</summary>
        public readonly int CurrPage;

        /// <summary>現在ページの先頭行番号（開始1から）</summary>
        public readonly int TopRow;

        /// <summary>現在ページの末尾行番号（開始1から）</summary>
        public readonly int BottomRow;

        /// <summary>デフォルトの１ページあたりの行数</summary>
        public readonly int DefaultPerPage = 500;

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        /// <param name="model"></param>
        public PageCalculator(QueryModel model)
        {
            //全体件数
            TotalCount = model.TotalCount;
            //1ページ当たりの行数（初期値20)
            PerPage = model.PerPage > 0 ? model.PerPage : DefaultPerPage;
            //末尾ページ
            LastPage = (int)Math.Ceiling((double)TotalCount / PerPage);
            //現在ページ
            CurrPage = model.CurrentPage;
            if (CurrPage < 1) CurrPage = 1;
            if (CurrPage > LastPage) CurrPage = LastPage;
            //該当ページの先頭行
            TopRow = (CurrPage == 0) ? 0 : (CurrPage - 1) * PerPage + 1;
            //該当ページの末尾行
            BottomRow = Math.Min(CurrPage * PerPage, TotalCount) ;
        }

        #endregion

        #region メソッド

        /// <summary>
        /// 先頭ページかどうか判定する
        /// </summary>
        /// <returns></returns>
        public bool IsFirstPage()
        {
            return CurrPage <= 1;
        }

        /// <summary>
        /// 末尾ページかどうか判定する
        /// </summary>
        /// <returns></returns>
        public bool IsLastPage()
        {
            return CurrPage >= LastPage;
        }

        #endregion

    }
}