namespace Pevewap.Core.Models
{
    /// <summary>
    /// 履歴モデル
    /// </summary>
    public class BackUpModel
    {

        /// <summary>
        /// 問い合わせ条件モデル
        /// </summary>
        public QueryModel Model { get; set; }

        /// <summary>
        /// 画面ID
        /// </summary>
        public string ScreenId { get; set; }

    }
}