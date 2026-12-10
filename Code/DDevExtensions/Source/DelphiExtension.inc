{$A+,B-,C+,D+,E-,F-,G+,H+,I+,J-,K-,L+,M-,N+,O+,P+,Q-,R-,S-,T-,U-,V+,W-,X+,Y+,Z1}

{------------------------------------------------------------------------------}
{ Compiler version defines for Delphi 10.2 Tokyo and higher                    }
{ Replaces jedi.inc - all these are always TRUE for Delphi 10.2+               }
{------------------------------------------------------------------------------}

{$DEFINE COMPILER6_UP}
{$DEFINE COMPILER7_UP}
{$DEFINE COMPILER9_UP}
{$DEFINE COMPILER10_UP}
{$DEFINE COMPILER11_UP}
{$DEFINE COMPILER12_UP}
{$DEFINE DELPHI2007_UP}
{$DEFINE IDE50}
{$DEFINE IDE50_UP}

{$IF CompilerVersion >= 35}
  { Delphi 11 Alexandria and higher }
  {$DEFINE COMPILER110_UP}
  {$DEFINE DELPHI28_UP}
{$IFEND}

{$DEFINE DDEVEXTENSIONS}

{$IFDEF COMPILER7_UP}
{$WARN UNSAFE_TYPE OFF}
{$WARN UNSAFE_CODE OFF}
{$WARN UNSAFE_CAST OFF}
{$ENDIF}


{$IFDEF RELEASE}
{$D-}
{$ENDIF}

{------------------------------------------------------------------------------}
{$DEFINE INCLUDE_PROJECTSETTINGS}
{$DEFINE INCLUDE_COMPILEPROGRESS}
{$DEFINE INCLUDE_IDEMENUHANDLER} // BDS IDE bugfix: Alt+F12 key bugfix
{$DEFINE INCLUDE_UNITSELECTOR}
{$DEFINE INCLUDE_KEYBINDINGS}
{$DEFINE INCLUDE_FILECLEANER}
{$DEFINE INCLUDE_COMPILEBACKUP}
{$DEFINE INCLUDE_FOCUSEDITOR}
{$DEFINE INCLUDE_FORMDESIGNER} // 1.4
{$DEFINE INCLUDE_STARTPARAMETERTEAM} // 1.5
{$DEFINE INCLUDE_FILESELECTOR} // 1.5
{$DEFINE INCLUDE_STRUCVIEWSEARCH} // 2.0
{$DEFINE INCLUDE_COMPONENTSELECTOR}
{$DEFINE INCLUDE_OLDPALETTE}
{$DEFINE INCLUDE_DEPENDENCYVIEWER}
{$DEFINE INCLUDE_UNUSEDUNITDETECTOR}
{$DEFINE INCLUDE_TODOAGGREGATOR}
{$DEFINE INCLUDE_CODESTYLECHECKER}
{$DEFINE INCLUDE_DEADCODEDETECTOR}
{$DEFINE INCLUDE_UNREACHABLECODEDETECTOR}
{$DEFINE INCLUDE_USESCLAUSEMANAGER}
{$DEFINE INCLUDE_DECIRCULARISER}
{$DEFINE INCLUDE_EMPTYEVENTHANDLERDETECTOR}
{$DEFINE INCLUDE_DFMPASCONSISTENCY}
{$DEFINE INCLUDE_DFMLINKGUARD}
{$DEFINE INCLUDE_CODEQUALITYANALYZER}
{$DEFINE INCLUDE_LIBRARYPATHSORTER}
{$DEFINE INCLUDE_PATHCOMPACTOR}
{$DEFINE INCLUDE_PROJECTGROUPSORTER}
{$DEFINE INCLUDE_PARALLELBUILD}
{$DEFINE INCLUDE_EXTERNALMODMONITOR}
{$DEFINE INCLUDE_METHODSEPARATORS}

{------------------------------------------------------------------------------}
// dependencies

// The registry of registered components ( RegisterComponents and FinalizePackage hooked process-wide on Win32 )
// is read only by the Old Palette, which is compiled for 10.2 Tokyo and older.  The Component Selector reads the
// IDE palette itself, so it no longer patches two RTL entry points for nothing ( 3.26.23 ).
{$IFDEF INCLUDE_OLDPALETTE}
 {$IF CompilerVersion <= 32.0} // 10.2 Tokyo-
  {$DEFINE NEED_COMPONENTMANAGER}
 {$IFEND}
{$ENDIF}

{------------------------------------------------------------------------------}
// version limitations

{$DEFINE ALWAYS_DEFINED}

{$IF CompilerVersion > 23.0} // XE2+
  {$UNDEF INCLUDE_STARTPARAMETERTEAM} // XE2's StartParameter are configuration-aware
{$IFEND}

{$IF CompilerVersion < 35.0} // Delphi 11+: the code-editor paint API (ToolsAPI.Editor) does not exist before it
  {$UNDEF INCLUDE_METHODSEPARATORS}
{$IFEND}

{------------------------------------------------------------------------------}

