namespace Pevewap.Core.Models
{
    /// <summary>
    /// 問い合わせ条件モデル
    /// </summary>
    public class QueryModel
    {

        #region プロパティ

        /// <summary>
        /// 全体件数
        /// </summary>
        public int TotalCount { get; set; }

        /// <summary>
        /// 現在ページ（1ページから）
        /// </summary>
        public int CurrentPage { get; set; }

        /// <summary>
        /// 1ページ当たりの表示件数
        /// </summary>
        public int PerPage { get; set; }

        /// <summary>
        /// ソートキー
        /// </summary>
        public string SortKey { get; set; }

        /// <summary>
        /// ソート順番
        /// </summary>
        public string SortType { get; set; }

        /// <summary>
        /// 全て選択の表示
        /// </summary>
        public bool VisibleSelectAll { get; set; }

        #endregion

    }
}