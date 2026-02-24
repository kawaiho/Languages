''' <summary>
''' トリミングのいろいろなモードを扱うクラス
''' </summary>
''' <remarks></remarks>
Public Class TrimMode

#Region "列挙型"

    ''' <summary>
    ''' 処理モードの列挙型
    ''' </summary>
    ''' <remarks></remarks>
    Public Enum eMode
        notSelect '範囲選択前
        selecting '範囲選択中
        selected  '範囲選択後
        scale     '範囲の拡大・縮小
        move      '範囲の移動
    End Enum

    ''' <summary>
    ''' スケール処理モードの列挙型
    ''' </summary>
    ''' <remarks></remarks>
    Public Enum eScaleMode
        top         '
        bottom      '
        right       '
        left        '
        leftTop     '
        leftBottom  '
        rightTop    '
        rightBottom '
    End Enum

#End Region

#Region "変数・プロパティ"

    '現在の処理モード
    Private _Number As eMode

    Public ReadOnly Property Number() As eMode
        Get
            Return _Number
        End Get
    End Property

    '現在の処理モードメッセージ用
    Private _Name As String = String.Empty

    Public ReadOnly Property Name() As String
        Get
            Return _Name
        End Get
    End Property

    '現在のスケール処理モード
    Private _ScaleNumber As eScaleMode

    Public ReadOnly Property ScaleNumber() As eScaleMode
        Get
            Return _ScaleNumber
        End Get
    End Property

    '現在のスケール処理モードメッセージ用
    Private _ScaleName As String = String.Empty

    Public ReadOnly Property ScaleName() As String
        Get
            Return _ScaleName
        End Get
    End Property

#End Region


    ''' <summary>
    ''' モードの設定
    ''' </summary>
    ''' <param name="e">処理モード</param>
    ''' <param name="e2">スケールモード</param>
    ''' <remarks></remarks>
    Public Sub SetNumber(ByVal e As eMode, Optional ByVal e2 As eScaleMode = eScaleMode.top)

        _Number = e

        Select Case e
            Case eMode.notSelect
                _Name = "選択されていません"
            Case eMode.selecting
                _Name = "選択中です"
            Case eMode.selected
                _Name = "選択されています"
            Case eMode.move
                _Name = "移動中です"
            Case eMode.scale
                _Name = "拡大・縮小中です"

                _ScaleNumber = e2

                Select Case e2
                    Case eScaleMode.top
                        _ScaleName = "上"
                    Case eScaleMode.rightTop
                        _ScaleName = "右上"
                    Case eScaleMode.right
                        _ScaleName = "右"
                    Case eScaleMode.rightBottom
                        _ScaleName = "右下"
                    Case eScaleMode.bottom
                        _ScaleName = "下"
                    Case eScaleMode.leftBottom
                        _ScaleName = "左下"
                    Case eScaleMode.left
                        _ScaleName = "左"
                    Case eScaleMode.leftTop
                        _ScaleName = "左上"
                End Select
            Case Else
                _Name = "処理モードが不明"
        End Select

    End Sub

End Class

