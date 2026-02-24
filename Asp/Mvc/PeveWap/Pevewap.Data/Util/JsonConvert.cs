using System.Collections.Generic;
using System.IO;
using System.Runtime.Serialization.Json;
using System.Text;

namespace Tisviz.Core.Util
{
    /// <summary>
    /// Jsonコンバータ
    /// </summary>
    /// <typeparam name="T">MODELオブジェクト</typeparam>
    public static class JsonConvert<T> where T : class
    {

        /// <summary>
        /// 単一JSONからMODELオブジェクトを生成
        /// </summary>
        /// <param name="jsonString">JSONデータ</param>
        /// <returns>MODELオブジェクト</returns>
        public static T JsonToModel(string jsonString)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // DataContractJsonSerializerをインスタンス化
            var serializer = new DataContractJsonSerializer(typeof(T));

            LogUtil.WriteEndMethod();       //メソッド終了

            // ReadObjectメソッドでJSONデータをModelオブジェクトに変換
            return (T)serializer.ReadObject(new MemoryStream(Encoding.Unicode.GetBytes(jsonString)));

        }

        /// <summary>
        /// 複数JSONからMODELオブジェクトを生成
        /// </summary>
        /// <param name="jsonString">JSONデータ</param>
        /// <returns>MODELオブジェクトを生成</returns>
        public static IList<T> JsonToModels(string jsonString)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // DataContractJsonSerializerをインスタンス化
            var serializer = new DataContractJsonSerializer(typeof(IList<T>));

            LogUtil.WriteEndMethod();       //メソッド終了

            // ReadObjectメソッドでJSONデータをModelオブジェクトに変換
            return (IList<T>)serializer.ReadObject(new MemoryStream(Encoding.Unicode.GetBytes(jsonString)));

        }

        /// <summary>
        /// MODELオブジェクトから単一JSONを生成
        /// </summary>
        /// <param name="model">MODELオブジェクト</param>
        /// <returns>JSONデータ</returns>
        public static string ModelToJson(T model)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // DataContractJsonSerializerをインスタンス化
            var serializer = new DataContractJsonSerializer(typeof(T));

            // JSONデータを書き込むためのMemoryStreamを作成
            var stream = new MemoryStream();
            // WriteObjectメソッドでModelオブジェクトに変換をJSONデータに変換
            serializer.WriteObject(stream, model);
            // 書き込んだMemoryStreamの内容を出力
            stream.Position = 0;
            var reader = new StreamReader(stream);

            string retString = reader.ReadToEnd();

            if (string.IsNullOrEmpty(retString))
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return "[]";
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return retString;
        }

        /// <summary>
        /// MODELオブジェクトから複数JSONを生成
        /// </summary>
        /// <param name="model">MODELオブジェクト</param>
        /// <returns>JSONデータ</returns>
        public static string ModelsToJson(IList<T> models)
        {
            LogUtil.WriteStartMethod();     //メソッド開始

            // DataContractJsonSerializerをインスタンス化
            var serializer = new DataContractJsonSerializer(typeof(IList<T>));

            // JSONデータを書き込むためのMemoryStreamを作成
            var stream = new MemoryStream();
            // WriteObjectメソッドでModelオブジェクトに変換をJSONデータに変換
            serializer.WriteObject(stream, models);
            // 書き込んだMemoryStreamの内容を出力
            stream.Position = 0;
            var reader = new StreamReader(stream);
            string retString = reader.ReadToEnd();

            if (string.IsNullOrEmpty(retString))
            {
                LogUtil.WriteEndMethod();       //メソッド終了

                return "[]";
            }

            LogUtil.WriteEndMethod();       //メソッド終了

            return retString;
        }

    }
}
