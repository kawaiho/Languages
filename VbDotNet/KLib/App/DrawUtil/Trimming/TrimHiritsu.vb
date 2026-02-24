''' <summary>
''' トリミングの際の縦：横の比率を扱うクラス
''' </summary>
''' <remarks></remarks>
Public Class TrimHiritsu

#Region "列挙型"

    ''' <summary>
    ''' 縦：横の比率の列挙型
    ''' </summary>
    ''' <remarks></remarks>
    Public Enum eHiritsu
        Free            'フリー選択
        OneToOne        '１：１
        FourToThree     '４：３
        FiveToFour      '５：４
    End Enum

#End Region

#Region "変数・プロパティ"

    '高さ÷横幅
    Private _Rate As Double
    Public ReadOnly Property Rate() As Double
        Get
            Return _Rate
        End Get
    End Property

    '表示名称
    Private _DisplayName As String
    Public ReadOnly Property DisplayName() As String
        Get
            Return _DisplayName
        End Get
    End Property

    '比率の値
    Private _Number As eHiritsu
    Public ReadOnly Property Number() As eHiritsu
        Get
            Return _Number
        End Get
    End Property

#End Region

#Region "コンストラクタ"

    Public Sub New()
        'デフォルトは比率なしにしておく
        SetNumber(eHiritsu.OneToOne)
    End Sub

#End Region

    ''' <summary>
    ''' 比率のセット
    ''' </summary>
    ''' <param name="e"></param>
    ''' <remarks></remarks>
    Public Sub SetNumber(ByVal e As eHiritsu)

        _Number = e

        Select Case e
            Case eHiritsu.Free
                _Rate = 1
                _DisplayName = "比率なし"
            Case eHiritsu.OneToOne
                _Rate = 1
                _DisplayName = "１：１"
            Case eHiritsu.FourToThree
                _Rate = 0.75
                _DisplayName = "４：３"
            Case eHiritsu.FiveToFour
                _Rate = 0.8
                _DisplayName = "５：４"
        End Select
    End Sub

End Class
