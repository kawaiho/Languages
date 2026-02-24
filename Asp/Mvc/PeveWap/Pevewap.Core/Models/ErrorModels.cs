using System.Collections.Generic;

namespace Pevewap.Core.Models
{
    /// <summary>
    /// エラーメッセージModel
    /// </summary>
    public class ErrorModels
    {
    
        #region プロパティ

        /// <summary>
        /// メッセージ区分
        /// </summary>
        public string MsgKbn { get; set; }

        /// <summary>
        /// メッセージ内容
        /// </summary>
        public IDictionary<string, string> MsgInfo { get; set; }

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public ErrorModels()
        {
            MsgInfo = new Dictionary<string, string>();
        }
        
        #endregion

    }
}