'設定情報を持つクラス
Public Class TrimmingIni

#Region "共有変数"

    Public Shared DBConnection As String = "Server=LT24kaihatsu2;uid=TicketUser;database=ticketTest;pwd=123"
    Public Shared ROOT_DIRECTORY As String = "D:\KawaiSystem\Develop\VisualBasic\Tool\トリミング\Doc\"

#End Region

#Region "変数"

    '▼以下は設定画面にてセットする
    '設定ファイルが無かったらデフォルト値が適用される

    '設定
    Private _PixelTop As Integer = 110
    Private _PixelHeight As Integer = 420

    'トリミング範囲の頭の比率(100%)
    Private _RateUp As Integer = 13 '頭の上のスペース
    Private _RateFace As Integer = 70 '頭のスペース

    '出力の比率 → 横幅 ／ 高さ
    Private _Hiritsu As TrimHiritsu.eHiritsu = TrimHiritsu.eHiritsu.Free

    '出力画質
    'とりあえず95に設定（サイズが近い）
    Private _Quality As Integer = 95

    '出力するサイズを固定する
    Private _OptFixedSize As E_FixedSize
    '固定サイズの横幅
    Private _FixedWidth As Integer = 420
    '固定サイズの高さ
    Private _FixedHeight As Integer = 420

    '▼それ以外の設定
    '入力方法
    'Public InputMethod As E_InputMethod = InputMethod.FromDB
    'Public OutputMethod As E_OutputMethod = OutputMethod.ToDB
    Public InputMethod As E_InputMethod = E_InputMethod.FromDB
    Public OutputMethod As E_OutputMethod = E_OutputMethod.ToDB

#End Region

#Region "列挙型"

    Public Enum E_InputMethod
        FromDB
        FromFile
    End Enum

    '出力方法
    Public Enum E_OutputMethod
        ToDB
        ToFile
    End Enum

    '出力するサイズを固定
    Public Enum E_FixedSize
        NoUse '利用しない
        Width '横幅を固定する
        Height '高さを固定する
    End Enum

#End Region

#Region "プロパティ"

    Public Property PixelTop() As Integer
        Get
            Return _PixelTop
        End Get
        Set(ByVal value As Integer)
            _PixelTop = value
        End Set
    End Property

    Public Property PixelHeight() As Integer
        Get
            Return _PixelHeight
        End Get
        Set(ByVal value As Integer)
            _PixelHeight = value
        End Set
    End Property

    Public Property RateUp() As Integer
        Get
            Return _RateUp
        End Get
        Set(ByVal value As Integer)
            _RateUp = value
        End Set
    End Property

    Public Property RateFace() As Integer
        Get
            Return _RateFace
        End Get
        Set(ByVal value As Integer)
            _RateFace = value
        End Set
    End Property

    Public Property Hiritsu() As TrimHiritsu.eHiritsu
        Get
            Return _Hiritsu
        End Get
        Set(ByVal value As TrimHiritsu.eHiritsu)
            _Hiritsu = value
        End Set
    End Property

    Public Property Quality() As Integer
        Get
            Return _Quality
        End Get
        Set(ByVal value As Integer)
            _Quality = value
        End Set
    End Property

    '出力するサイズを固定する
    Public Property OptFixedSize() As E_FixedSize
        Get
            Return _OptFixedSize
        End Get
        Set(ByVal value As E_FixedSize)
            _OptFixedSize = value
        End Set
    End Property

    '固定サイズの横幅
    Public Property FixedWidth() As Integer
        Get
            Return _FixedWidth
        End Get
        Set(ByVal value As Integer)
            _FixedWidth = value
        End Set
    End Property

    '固定サイズの高さ
    Public Property FixedHeight() As Integer
        Get
            Return _FixedHeight
        End Get
        Set(ByVal value As Integer)
            _FixedHeight = value
        End Set
    End Property

#End Region

End Class
