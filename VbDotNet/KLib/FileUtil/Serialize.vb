Imports System.Reflection

Namespace FileUtil

    ''' <summary>
    ''' シリアライズクラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class Serialize

#Region "変数・プロパティ"

        'スタック
        Private _Stack As StackFrame = Nothing
        Public ReadOnly Property Stack() As StackFrame
            Get
                Return _Stack
            End Get
        End Property

#End Region


        ''' <summary>
        ''' データセット ⇒ ファイル
        ''' </summary>
        ''' <param name="ds">データセット</param>
        ''' <param name="filename">ファイル名</param>
        ''' <remarks></remarks>
        Public Sub SerializeDataSet(ByVal ds As DataSet, ByVal filename As String)

            Try
                'ファイルの作成(ディレクトリも作成される)
                '⇒絶対パス指定の場合、ファイルが無いと例外(ファイルが無い)が発生する為、あらかじめ作成しておく
                Dim c As New FileUtil.FileMethod
                c.CreateFile(filename)

                'シリアライズ
                Dim ser As System.Xml.Serialization.XmlSerializer = New System.Xml.Serialization.XmlSerializer(GetType(DataSet))
                Dim writer As System.IO.TextWriter = New System.IO.StreamWriter(filename)
                ser.Serialize(writer, ds)
                writer.Close()

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' ファイル ⇒ データセット
        ''' </summary>
        ''' <param name="ds">データセット</param>
        ''' <param name="filename">ファイル名</param>
        ''' <remarks></remarks>
        Public Sub DeSerializeDataSet(ByRef ds As DataSet, ByVal filename As String)

            Try
                Dim ser As System.Xml.Serialization.XmlSerializer = New System.Xml.Serialization.XmlSerializer(GetType(DataSet))
                Dim reader As System.IO.TextReader = New System.IO.StreamReader(filename)
                ds = DirectCast(ser.Deserialize(reader), DataSet)
                reader.Close()

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' データテーブル ⇒ ファイル
        ''' </summary>
        ''' <param name="dt">データテーブル</param>
        ''' <param name="filename">ファイル名</param>
        ''' <remarks></remarks>
        Public Sub SerializeDataTable(ByVal dt As DataTable, ByVal filename As String)

            Try
                'ファイルの作成(ディレクトリも作成される)
                '⇒絶対パス指定の場合、ファイルが無いと例外(ファイルが無い)が発生する為、あらかじめ作成しておく
                Dim c As New FileUtil.FileMethod
                c.CreateFile(filename)

                'シリアライズ
                Dim ser As System.Xml.Serialization.XmlSerializer = New System.Xml.Serialization.XmlSerializer(GetType(DataTable))
                Dim writer As System.IO.TextWriter = New System.IO.StreamWriter(filename)
                ser.Serialize(writer, dt)
                writer.Close()

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' ファイル ⇒ データテーブル
        ''' </summary>
        ''' <param name="dt">データテーブル</param>
        ''' <param name="filename">ファイル名</param>
        ''' <remarks></remarks>
        Public Sub DeSerializeDataTable(ByRef dt As DataTable, ByVal filename As String)

            Try
                Dim ser As System.Xml.Serialization.XmlSerializer = New System.Xml.Serialization.XmlSerializer(GetType(DataTable))
                Dim reader As System.IO.TextReader = New System.IO.StreamReader(filename)
                dt = DirectCast(ser.Deserialize(reader), DataTable)
                reader.Close()

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' 文字列 ⇒ ファイル
        ''' </summary>
        ''' <param name="st">文字列</param>
        ''' <param name="filename">ファイル名</param>
        ''' <remarks></remarks>
        Public Sub SerializeString(ByVal st As String, ByVal filename As String)

            Try
                'ファイルの作成(ディレクトリも作成される)
                '⇒絶対パス指定の場合、ファイルが無いと例外(ファイルが無い)が発生する為、あらかじめ作成しておく
                Dim c As New FileUtil.FileMethod
                c.CreateFile(filename)

                'シリアライズ
                Dim ser As System.Xml.Serialization.XmlSerializer = New System.Xml.Serialization.XmlSerializer(GetType(String))
                Dim writer As System.IO.TextWriter = New System.IO.StreamWriter(filename)
                ser.Serialize(writer, st)
                writer.Close()

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

        ''' <summary>
        ''' ファイル ⇒ 文字列
        ''' </summary>
        ''' <param name="st">文字列</param>
        ''' <param name="filename">ファイル名</param>
        ''' <remarks></remarks>
        Public Sub DeSerializeString(ByRef st As String, ByVal filename As String)

            Try
                Dim ser As System.Xml.Serialization.XmlSerializer = New System.Xml.Serialization.XmlSerializer(GetType(String))
                Dim reader As System.IO.TextReader = New System.IO.StreamReader(filename)
                st = DirectCast(ser.Deserialize(reader), String)
                reader.Close()

            Catch ex As Exception
                Throw ex
            End Try

        End Sub

    End Class

End Namespace
