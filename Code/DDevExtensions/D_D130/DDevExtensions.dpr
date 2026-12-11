{******************************************************************************}
{*                                                                            *}
{* DDevExtensions                                                             *}
{*                                                                            *}
{* (C) 2006-2011 Andreas Hausladen                                            *}
{*                                                                            *}
{******************************************************************************}

{
04/01/2026 - Version 3.2.1 - Bugfix for TextHeight option.
}

library DDevExtensions;

{$WEAKLINKRTTI ON}
{$RTTI EXPLICIT METHODS([]) PROPERTIES([]) FIELDS([])}

{$IFDEF WIN64}
  {$LIBSUFFIX 'D130x64'}
{$ELSE}
  {$LIBSUFFIX 'D130'}
{$ENDIF}

{$I ..\Source\DelphiExtension.inc}

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  ToolsAPI,
  Vcl.Dialogs,
  Main in '..\Source\Main.pas',
  AppConsts in '..\Source\AppConsts.pas',
  Splash in '..\Source\Splash.pas',
  ComponentManager in '..\Source\ComponentManager.pas',
  NativeProgressForm in '..\Source\CompileProgress\NativeProgressForm.pas',
  CompileProgress in '..\Source\CompileProgress\CompileProgress.pas',
  UnitMetrics in '..\Source\CompileProgress\UnitMetrics.pas',
  FrmProjectSettingsSetVersioninfo in '..\Source\ProjectSettings\FrmProjectSettingsSetVersioninfo.pas' {FormProjectSettingsSetVersioninfo},
  IDEMenuHandler in '..\Source\IDEMenuHandler\IDEMenuHandler.pas',
  DtmImages in '..\Source\DtmImages.pas' {DataModuleImages: TDataModule},
  FrmeOptionPageCompilerProgress in '..\Source\CompileProgress\FrmeOptionPageCompilerProgress.pas' {FrameOptionPageCompilerProgress: TFrame},
  CtrlUtils in '..\Source\CtrlUtils.pas',
  FrmExcelExport in '..\Source\ExcelExport\FrmExcelExport.pas' {FormExcelExport},
  FrmeOptionPageUnitSelector in '..\Source\UnitSelector\FrmeOptionPageUnitSelector.pas' {FrameOptionPageUnitSelector: TFrame},
  FrmeOptionPageKeybindings in '..\Source\Keybindings\FrmeOptionPageKeybindings.pas' {FrameOptionPageKeybindings: TFrame},
  PluginConfig in '..\Source\PluginConfig.pas',
  PluginConfigCore in '..\Source\PluginConfigCore.pas',
  FrmeOptionPageFileCleaner in '..\Source\FileCleaner\FrmeOptionPageFileCleaner.pas' {FrameOptionPageFileCleaner: TFrame},
  FrmeOptionPageCompileBackup in '..\Source\CompileBackup\FrmeOptionPageCompileBackup.pas' {FrameOptionPageCompileBackup: TFrame},
  RegisterPlugins in '..\Source\RegisterPlugins.pas',
  FeatureSwitches in '..\Source\FeatureSwitches.pas',
  LabelMarginHelper in '..\Source\FormDesignerHelpers\LabelMarginHelper.pas',
  FrmeOptionPageFormDesigner in '..\Source\FormDesignerHelpers\FrmeOptionPageFormDesigner.pas' {FrameOptionPageFormDesigner: TFrame},
  FrmeBase in '..\Source\FrmeBase.pas' {FrameBase: TFrame},
  FrmFileSelector in '..\Source\FileSelector\FrmFileSelector.pas' {FormFileSelector},
  RemoveExplicitProperty in '..\Source\FormDesignerHelpers\RemoveExplicitProperty.pas',
  RemovePixelsPerInchProperty in '..\Source\FormDesignerHelpers\RemovePixelsPerInchProperty.pas',
  RemoveTextHeightProperty in '..\Source\FormDesignerHelpers\RemoveTextHeightProperty.pas',
  DesignerSizeGuides in '..\Source\FormDesignerHelpers\DesignerSizeGuides.pas',
  DSUFeatures in '..\Source\DSUFeatures\DSUFeatures.pas',
  FrmeOptionPageDSUFeatures in '..\Source\DSUFeatures\FrmeOptionPageDSUFeatures.pas' {FrameOptionPageDSUFeatures: TFrame},
  ComponentSelector in '..\Source\ComponentSelector\ComponentSelector.pas',
  FrmeOptionPageComponentSelector in '..\Source\ComponentSelector\FrmeOptionPageComponentSelector.pas' {FrameOptionPageComponentSelector: TFrame},
  InterceptIntf in '..\..\..\CompileInterceptor\Source\InterceptIntf.pas',
  InterceptLoader in '..\..\..\CompileInterceptor\Source\InterceptLoader.pas',
  DelphiDesignerParser in '..\..\..\Shared\PascalParser\DelphiDesignerParser.pas',
  DelphiExpr in '..\..\..\Shared\PascalParser\DelphiExpr.pas',
  DelphiLexer in '..\..\..\Shared\PascalParser\DelphiLexer.pas',
  DelphiParserContainers in '..\..\..\Shared\PascalParser\DelphiParserContainers.pas',
  DelphiPreproc in '..\..\..\Shared\PascalParser\DelphiPreproc.pas',
  IDENotifiers in '..\..\..\Shared\IDE\IDENotifiers.pas',
  ModuleData in '..\..\..\Shared\IDE\ModuleData.pas',
  ProjectResource in '..\..\..\Shared\IDE\ProjectResource.pas',
  IDEHooks in '..\..\..\Shared\IDE\IDEHooks.pas',
  ImportHooking in '..\..\..\Shared\ImportHooking.pas',
  ProjectData in '..\..\..\Shared\IDE\ProjectData.pas',
  SimpleXmlDoc in '..\..\..\Shared\Xml\SimpleXmlDoc.pas',
  SimpleXmlIntf in '..\..\..\Shared\Xml\SimpleXmlIntf.pas',
  SimpleXmlImport in '..\..\..\Shared\Xml\SimpleXmlImport.pas',
  UnitVersionInfo in '..\..\..\Shared\IDE\UnitVersionInfo.pas',
  IDEUtils in '..\..\..\Shared\IDE\IDEUtils.pas',
  IDEHashLists in '..\..\..\Shared\IDE\IDEHashLists.pas',
  DirMacros in '..\..\..\Shared\IDE\DirMacros.pas',
  VersionInfoKeys in '..\..\..\Shared\IDE\VersionInfoKeys.pas',
  Hooking in '..\..\..\Shared\Hooking.pas',
  FrmOptions in '..\..\..\Shared\IDE\Options\FrmOptions.pas' {FormOptions},
  FrmTreePages in '..\..\..\Shared\IDE\Options\FrmTreePages.pas' {FormTreePages},
  FrmBase in '..\..\..\Shared\IDE\FrmBase.pas' {FormBase},
  HtHint in '..\..\..\Shared\IDE\HtHint.pas',
  ToolsAPIHelpers in '..\..\..\Shared\IDE\ToolsAPIHelpers.pas',
  FrmDDevExtOptions in '..\Source\FrmDDevExtOptions.pas' {FormDDevExtOptions},
  FrmSwitchToModuleProject in '..\Source\CompileProgress\FrmSwitchToModuleProject.pas' {FormSwitchToModuleProject},
  FocusEditor in '..\Source\Editor\FocusEditor.pas',
  StrucViewSearch in '..\Source\DSUFeatures\StrucViewSearch.pas',
  EditPopupCtrl in '..\Source\EditPopupCtrl.pas',
  VirtTreeHandler in '..\Source\VirtTreeHandler.pas',
  StartParameterClasses in '..\Source\StartParameterManager\StartParameterClasses.pas',
  StartParameterCtrl in '..\Source\StartParameterManager\StartParameterCtrl.pas',
  StartParameterManagerReg in '..\Source\StartParameterManager\StartParameterManagerReg.pas',
  FrmeOptionPageStartParameterTeam in '..\Source\StartParameterTeam\FrmeOptionPageStartParameterTeam.pas',
  CompilerClearOtherStates in '..\Source\CompileProgress\CompilerClearOtherStates.pas',
  TaskbarIntf in '..\Source\TaskbarIntf.pas',
  FrmReloadFiles in '..\Source\Editor\FrmReloadFiles.pas' {FormReloadFiles},
  DocModuleHandler in '..\Source\Editor\DocModuleHandler.pas',
  CodeInsightHandling in '..\Source\Editor\CodeInsightHandling.pas',
  DisableAlphaSortClassCompletion in '..\Source\DSUFeatures\DisableAlphaSortClassCompletion.pas',
  FrmBuildStatistics in '..\Source\CompileProgress\FrmBuildStatistics.pas' {FormBuildStatistics},
  DependencyViewer in '..\Source\DependencyViewer\DependencyViewer.pas',
  DependencyViewerCore in '..\Source\DependencyViewer\DependencyViewerCore.pas',
  FrmDependencyViewer in '..\Source\DependencyViewer\FrmDependencyViewer.pas' {FormDependencyViewer},
  FrmeOptionPageDependencyViewer in '..\Source\DependencyViewer\FrmeOptionPageDependencyViewer.pas' {FrameOptionPageDependencyViewer: TFrame},
  FrmLayerConfig in '..\Source\DependencyViewer\FrmLayerConfig.pas' {FormLayerConfig},
  UnusedUnitDetector in '..\Source\UnusedUnitDetector\UnusedUnitDetector.pas',
  UnusedUnitCore in '..\Source\UnusedUnitDetector\UnusedUnitCore.pas',
  ProjectSources in '..\..\..\Shared\PascalParser\ProjectSources.pas',
  FrmUnusedUnitDetector in '..\Source\UnusedUnitDetector\FrmUnusedUnitDetector.pas' {FormUnusedUnitDetector},
  FrmeOptionPageUnusedUnitDetector in '..\Source\UnusedUnitDetector\FrmeOptionPageUnusedUnitDetector.pas' {FrameOptionPageUnusedUnitDetector: TFrame},
  TodoAggregator in '..\Source\TodoAggregator\TodoAggregator.pas',
  TodoAggregatorCore in '..\Source\TodoAggregator\TodoAggregatorCore.pas',
  FrmTodoAggregator in '..\Source\TodoAggregator\FrmTodoAggregator.pas' {FormTodoAggregator},
  FrmeOptionPageTodoAggregator in '..\Source\TodoAggregator\FrmeOptionPageTodoAggregator.pas' {FrameOptionPageTodoAggregator: TFrame},
  CodeStyleCore in '..\Source\CodeStyleChecker\CodeStyleCore.pas',
  CodeStyleChecker in '..\Source\CodeStyleChecker\CodeStyleChecker.pas',
  FrmCodeStyleChecker in '..\Source\CodeStyleChecker\FrmCodeStyleChecker.pas' {FormCodeStyleChecker},
  FrmeOptionPageCodeStyle in '..\Source\CodeStyleChecker\FrmeOptionPageCodeStyle.pas' {FrameOptionPageCodeStyle: TFrame},
  FrmTypePrefixEditor in '..\Source\CodeStyleChecker\FrmTypePrefixEditor.pas' {FormTypePrefixEditor},
  DeadCodeDetector in '..\Source\DeadCodeDetector\DeadCodeDetector.pas',
  DeadCodeCore in '..\Source\DeadCodeDetector\DeadCodeCore.pas',
  FrmDeadCodeDetector in '..\Source\DeadCodeDetector\FrmDeadCodeDetector.pas' {FormDeadCodeDetector},
  FrmeOptionPageDeadCode in '..\Source\DeadCodeDetector\FrmeOptionPageDeadCode.pas' {FrameOptionPageDeadCode: TFrame},
  UnreachableCodeDetector in '..\Source\UnreachableCodeDetector\UnreachableCodeDetector.pas',
  UnreachableCodeCore in '..\Source\UnreachableCodeDetector\UnreachableCodeCore.pas',
  FrmUnreachableCodeDetector in '..\Source\UnreachableCodeDetector\FrmUnreachableCodeDetector.pas' {FormUnreachableCodeDetector},
  FrmeOptionPageUnreachableCode in '..\Source\UnreachableCodeDetector\FrmeOptionPageUnreachableCode.pas' {FrameOptionPageUnreachableCode: TFrame},
  UsesClauseManagerCore in '..\Source\UsesClauseManager\UsesClauseManagerCore.pas',
  DecirculariserCore in '..\Source\Decirculariser\DecirculariserCore.pas',
  IdeUnitSource in '..\Source\Decirculariser\IdeUnitSource.pas',
  Decirculariser in '..\Source\Decirculariser\Decirculariser.pas',
  FrmDecirculariser in '..\Source\Decirculariser\FrmDecirculariser.pas' {FormDecirculariser},
  FrmeOptionPageDecirculariser in '..\Source\Decirculariser\FrmeOptionPageDecirculariser.pas' {FrameOptionPageDecirculariser: TFrame},
  UsesClauseManager in '..\Source\UsesClauseManager\UsesClauseManager.pas',
  FrmUsesClauseManager in '..\Source\UsesClauseManager\FrmUsesClauseManager.pas' {FormUsesClauseManager},
  FrmeOptionPageUsesClause in '..\Source\UsesClauseManager\FrmeOptionPageUsesClause.pas' {FrameOptionPageUsesClause: TFrame},
  EmptyEventHandlerCore in '..\Source\EmptyEventHandlerDetector\EmptyEventHandlerCore.pas',
  EmptyEventHandlerDetector in '..\Source\EmptyEventHandlerDetector\EmptyEventHandlerDetector.pas',
  FrmEmptyEventHandlerDetector in '..\Source\EmptyEventHandlerDetector\FrmEmptyEventHandlerDetector.pas' {FormEmptyEventHandlerDetector},
  FrmeOptionPageEmptyHandler in '..\Source\EmptyEventHandlerDetector\FrmeOptionPageEmptyHandler.pas' {FrameOptionPageEmptyHandler: TFrame},
  DfmPasConsistency in '..\Source\DfmPasConsistency\DfmPasConsistency.pas',
  DfmPasConsistencyCore in '..\Source\DfmPasConsistency\DfmPasConsistencyCore.pas',
  FrmDfmPasConsistency in '..\Source\DfmPasConsistency\FrmDfmPasConsistency.pas' {FormDfmPasConsistency},
  FrmeOptionPageDfmPas in '..\Source\DfmPasConsistency\FrmeOptionPageDfmPas.pas' {FrameOptionPageDfmPas: TFrame},
  CodeQualityCore in '..\Source\CodeQualityAnalyzer\CodeQualityCore.pas',
  CodeQualityAnalyzer in '..\Source\CodeQualityAnalyzer\CodeQualityAnalyzer.pas',
  FrmCodeQualityAnalyzer in '..\Source\CodeQualityAnalyzer\FrmCodeQualityAnalyzer.pas' {FormCodeQualityAnalyzer},
  FrmeOptionPageCodeQuality in '..\Source\CodeQualityAnalyzer\FrmeOptionPageCodeQuality.pas' {FrameOptionPageCodeQuality: TFrame},
  PathCompactorCore in '..\Source\PathCompactor\PathCompactorCore.pas',
  LibraryPathBackups in '..\Source\LibraryPathSorter\LibraryPathBackups.pas',
  LibraryPathSorter in '..\Source\LibraryPathSorter\LibraryPathSorter.pas',
  FrmLibraryPathSorter in '..\Source\LibraryPathSorter\FrmLibraryPathSorter.pas' {FormLibraryPathSorter},
  PathCompactorEnvVars in '..\Source\PathCompactor\PathCompactorEnvVars.pas',
  PathCompactor in '..\Source\PathCompactor\PathCompactor.pas',
  FrmPathCompactor in '..\Source\PathCompactor\FrmPathCompactor.pas' {FormPathCompactor},
  ProjectGroupSorterCore in '..\Source\ProjectGroupSorter\ProjectGroupSorterCore.pas',
  ProjectGroupSorter in '..\Source\ProjectGroupSorter\ProjectGroupSorter.pas',
  ParallelBuildCore in '..\Source\ParallelBuild\ParallelBuildCore.pas',
  ParallelBuildRunner in '..\Source\ParallelBuild\ParallelBuildRunner.pas',
  ParallelBuild in '..\Source\ParallelBuild\ParallelBuild.pas',
  FrmeOptionPageParallelBuild in '..\Source\ParallelBuild\FrmeOptionPageParallelBuild.pas' {FrameOptionPageParallelBuild: TFrame},
  FileWatcher in '..\..\..\Shared\FileWatcher.pas',
  ExternalModMonitor in '..\Source\ExternalModMonitor\ExternalModMonitor.pas',
  FrmeOptionPageExternalModMonitor in '..\Source\ExternalModMonitor\FrmeOptionPageExternalModMonitor.pas' {FrameOptionPageExternalModMonitor: TFrame},
  MethodSeparatorsCore in '..\Source\MethodSeparators\MethodSeparatorsCore.pas',
  MethodSeparators in '..\Source\MethodSeparators\MethodSeparators.pas',
  FrmeOptionPageMethodSeparators in '..\Source\MethodSeparators\FrmeOptionPageMethodSeparators.pas' {FrameOptionPageMethodSeparators: TFrame},
  gllDelphiDFMParser in '..\..\..\Shared\PascalParser\gllDelphiDFMParser.pas',
  gllDfmCompare in '..\..\..\Shared\PascalParser\gllDfmCompare.pas',
  DfmLinkGuardCore in '..\Source\DfmLinkGuard\DfmLinkGuardCore.pas',
  DfmLinkGuard in '..\Source\DfmLinkGuard\DfmLinkGuard.pas',
  FrmeOptionPageDfmLinkGuard in '..\Source\DfmLinkGuard\FrmeOptionPageDfmLinkGuard.pas' {FrameOptionPageDfmLinkGuard: TFrame};

var
  AboutBoxServices: IOTAAboutBoxServices = nil;
  AboutBoxIndex: Integer = 0;

procedure DoneWizard;
begin
  try
    try
      UninstallHooks;
    finally
      if AboutBoxServices <> nil then
      begin
        AboutBoxServices.RemovePluginInfo(AboutBoxIndex);
        AboutBoxServices := nil;
      end;
    end;
  except
    on E: Exception do
    begin
      {$IFNDEF CPUX64}
      MessageBox(0, PChar(E.Message), PChar('DDevExtensions - ' + string(E.ClassName)), MB_OK or MB_ICONERROR);
      {$ELSE}
      LogWin64UnloadStep('DoneWizard', E); // silent on screen, but never without a trace
      {$ENDIF}
      // Win64: the IDE tears down design-time BPLs (notably ElevateDB's
      // edbrun240rsdelphiwin6413.bpl) in a different order than Win32, and a
      // dependent-BPL AV during their own finalization bubbles up to our outer
      // try/except. We have no recourse — the IDE is exiting anyway — so swallow
      // the exception silently rather than misattribute the AV to our plugin via
      // a "DDevExtensions - EAccessViolation" dialog. The IDE's own JIT exception
      // handler still gets a chance to show its native dialog if it wants to.
    end;
  end;
end;

function InitWizard(const BorlandIDEServices: IBorlandIDEServices;
  RegisterProc: TWizardRegisterProc; var Terminate: TWizardTerminateProc): Boolean; stdcall;
begin
  Terminate := DoneWizard;
  Result := True;
  if Supports(BorlandIDEServices, IOTAAboutBoxServices, AboutBoxServices) then
  begin
    AboutBoxIndex := AboutBoxServices.AddPluginInfo(
      sPluginName,
      sPluginName + sLineBreak +
      sLineBreak +
      sPluginCopyright + sLineBreak +
      'Use at your own risk.',
      0
    );
  end;

  // No exception may leave this stdcall entry point into the IDE's expert loader: it would arrive there
  // with no word of which expert failed.  Report it here, and keep Terminate so DoneWizard still undoes
  // whatever part of InstallHooks did run.
  try
    InstallHooks;
  except
    on E: Exception do
      MessageBox(0, PChar('DDevExtensions could not start completely:' + sLineBreak + sLineBreak +
        string(E.ClassName) + ': ' + E.Message), 'DDevExtensions', MB_OK or MB_ICONERROR or MB_TASKMODAL);
  end;
end;

exports
  InitWizard name WizardEntryPoint;

begin
  {$R ..\Version.res}
  ShowOnSplashScreen;
end.

