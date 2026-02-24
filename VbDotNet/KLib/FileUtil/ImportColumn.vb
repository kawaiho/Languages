Namespace FileUtil

    ''' <summary>
    ''' 列情報クラス
    ''' </summary>
    ''' <remarks></remarks>
    Public Class ImportColumn

        'Private _ColumnNo As Integer
        Private _HeaderColumnNM As String = String.Empty
        'Private _TableColumnNM As String = String.Empty
        Private _Type As ColumnType
        Private _ByteLength As Decimal
        Private _IsEssential As Boolean
        Private _DefaultValue As String = String.Empty

        ''' <summary>
        ''' 列の型
        ''' </summary>
        ''' <remarks></remarks>
        Enum ColumnType
            CharType
            NumberType
            DecimalType
            DateType
            DateTimeType
        End Enum

        ' ''' <summary>
        ' ''' 列ナンバー
        ' ''' </summary>
        ' ''' <value></value>
        ' ''' <returns></returns>
        ' ''' <remarks>一番左の列を１とする</remarks>
        'Property ColumnNo As Integer
        '    Set(ByVal value As Integer)
        '        _ColumnNo = value
        '    End Set
        '    Get
        '        Return _ColumnNo
        '    End Get
        'End Property

        ''' <summary>
        ''' ヘッダーの列名
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Property HeaderColumnNM As String
            Set(ByVal value As String)
                _HeaderColumnNM = value
            End Set
            Get
                Return _HeaderColumnNM
            End Get
        End Property

        'Property TableColumnNM As String
        '    Set(ByVal value As String)
        '        _TableColumnNM = value
        '    End Set
        '    Get
        '        Return _TableColumnNM
        '    End Get
        'End Property

        ''' <summary>
        ''' データ型
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks>テーブルの列に合わせる</remarks>
        Property Type As ColumnType
            Set(ByVal value As ColumnType)
                _Type = value
            End Set
            Get
                Return _Type
            End Get
        End Property

        ''' <summary>
        ''' バイトの長さ
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks>日付、日時の場合は使用されない</remarks>
        Property ByteLength As Decimal
            Set(ByVal value As Decimal)
                _ByteLength = value
            End Set
            Get
                Return _ByteLength
            End Get
        End Property

        ''' <summary>
        ''' 必須かどうか
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Property IsEssential As Boolean
            Set(ByVal value As Boolean)
                _IsEssential = value
            End Set
            Get
                Return _IsEssential
            End Get
        End Property

        ''' <summary>
        ''' デフォルト値
        ''' </summary>
        ''' <value></value>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Property DefaultValue As String
            Set(ByVal value As String)
                _DefaultValue = value
            End Set
            Get
                Return _DefaultValue
            End Get
        End Property


#Region "コンストラクタ"

        ''' <summary>
        ''' ヘッダー列の作成
        ''' </summary>
        ''' <param name="hColNM">ヘッダー列名</param>
        ''' <param name="type">型</param>
        ''' <param name="len">バイトの長さ</param>
        ''' <param name="ess">必須入力とするかどうか</param>
        ''' <param name="def">デフォルト値</param>
        ''' <remarks></remarks>
        Public Sub New(ByVal hColNM As String, ByVal type As ColumnType, ByVal len As Decimal, ByVal ess As Boolean, Optional ByVal def As String = "")

            _HeaderColumnNM = hColNM
            _Type = type
            _ByteLength = len
            _IsEssential = ess
            _DefaultValue = def

        End Sub

        ' ''' <summary>
        ' ''' ヘッダー列の作成
        ' ''' </summary>
        ' ''' <param name="no">列№</param>
        ' ''' <param name="hColNM">ヘッダー列名</param>
        ' ''' <param name="tColNM">格納するテーブルの列名</param>
        ' ''' <param name="type">型</param>
        ' ''' <param name="len">バイトの長さ</param>
        ' ''' <param name="ess">必須入力とするかどうか</param>
        ' ''' <param name="def">デフォルト値</param>
        ' ''' <remarks></remarks>
        'Public Sub New(ByVal no As Integer, ByVal hColNM As String, ByVal tColNM As String, ByVal type As ColumnType, ByVal len As Decimal, ByVal ess As Boolean, Optional ByVal def As String = "")

        '    _ColumnNo = no
        '    _HeaderColumnNM = hColNM
        '    _TableColumnNM = tColNM
        '    _Type = type
        '    _ByteLength = len
        '    _IsEssential = ess
        '    _DefaultValue = def

        'End Sub

#End Region


    End Class

End Namespace
