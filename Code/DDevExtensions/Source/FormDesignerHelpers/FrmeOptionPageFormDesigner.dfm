inherited FrameOptionPageFormDesigner: TFrameOptionPageFormDesigner
  Width = 372
  Height = 380
  inherited pnlClient: TPanel
    Width = 372
    Height = 331
    object cbxActive: TCheckBox
      Left = 8
      Top = 8
      Width = 113
      Height = 17
      Caption = '&Active'
      TabOrder = 0
      OnClick = cbxActiveClick
    end
    object cbxLabelMargin: TCheckBox
      Left = 24
      Top = 31
      Width = 313
      Height = 17
      Caption = 'Set TLabel.Margins.Bottom to zero'
      TabOrder = 1
    end
    object chkRemoveExplicitProperties: TCheckBox
      Left = 24
      Top = 54
      Width = 313
      Height = 17
      Caption = 'Do not store the Explicit* properties into the DFM'
      TabOrder = 2
    end
    object chkRemovePixelsPerInchProperty: TCheckBox
      Left = 24
      Top = 77
      Width = 340
      Height = 17
      Caption = 'Do not store the PixelsPerInch property into the DFM'
      TabOrder = 3
    end
    object chkRemoveTextHeightProperty: TCheckBox
      Left = 24
      Top = 100
      Width = 340
      Height = 17
      Caption = 'Do not store the TextHeight property into the DFM'
      TabOrder = 4
    end
    object chkSizeGuides: TCheckBox
      Left = 24
      Top = 123
      Width = 340
      Height = 17
      Caption = 'Show window size guides around the designed form'
      TabOrder = 5
      OnClick = chkSizeGuidesClick
    end
    object clbSizeGuides: TCheckListBox
      Left = 40
      Top = 146
      Width = 220
      Height = 177
      ItemHeight = 15
      TabOrder = 6
    end
  end
  inherited pnlDescription: TPanel
    Width = 372
    inherited bvlSplitter: TBevel
      Width = 372
    end
    inherited lblDescription: TLabel
      Width = 212
      Caption = 'Configure the form designer enhancements.'
    end
  end
end
