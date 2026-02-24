using Oracle.DataAccess.Client;
using System.Collections.Generic;
using System.Data;

namespace Pevewap.Core.Transaction
{
    /// <summary>
    /// 　DBパラメータリスト　汎用クラス
    /// </summary>
    public class OracleParameters : List<OracleParameter>
    {

        /// <summary>
        ///  パラメータを追加する
        /// </summary>
        /// <param name="key"></param>
        /// <param name="value"></param>
        public void Add(string key, object value)
        {
            this.Add(new OracleParameter(key, value));
        }

        /// <summary>
        /// パラメータを追加する
        /// </summary>
        /// <param name="key"></param>
        /// <param name="type"></param>
        /// <param name="size"></param>
        /// <param name="value"></param>
        /// <param name="direction"></param>
        public void AddPm(string key, OracleDbType type, int size, object value, ParameterDirection direction)
        {
            this.Add(new OracleParameter(key, type, size, value, direction));
        }

    }
}