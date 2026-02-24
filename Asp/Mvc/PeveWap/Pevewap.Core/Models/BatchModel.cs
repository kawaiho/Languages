namespace Pevewap.Core.Models
{
    /// <summary>
    /// バッチ情報モデル
    /// </summary>
    public class BatchModel
    {

        /// <summary>
        /// 実績集計日
        /// </summary>
        public string ReportingResultDate { get; set; }

        /// <summary>
        /// 当年度
        /// </summary>
        public string CurrentYear { get; set; }

        /// <summary>
        /// 当年月
        /// </summary>
        public string CurrentYearMonth { get; set; }

    }
}