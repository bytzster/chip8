//
//  AppDelegate.m
//  Chip8
//
//  Created by Joel Reed on 3/4/14.
//  Copyright (c) 2014 Joel Reed. All rights reserved.
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.

#import "AppDelegate.h"

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@interface Chip8StateGridView : NSView

- (void)configureRows:(NSUInteger)rows
             columns:(NSUInteger)columns
            cellSize:(NSSize)cellSize
       intercellSize:(NSSize)intercellSize
           alignment:(NSTextAlignment)alignment;
- (void)setStringValue:(NSString *)value atRow:(NSUInteger)row column:(NSUInteger)column;

@end

@implementation Chip8StateGridView {
    NSMutableArray<NSMutableArray<NSTextField *> *> *cells;
}

- (BOOL)isFlipped
{
    return YES;
}

- (void)configureRows:(NSUInteger)rows
             columns:(NSUInteger)columns
            cellSize:(NSSize)cellSize
       intercellSize:(NSSize)intercellSize
           alignment:(NSTextAlignment)alignment
{
    for (NSView *subview in self.subviews) {
        [subview removeFromSuperview];
    }

    cells = [NSMutableArray arrayWithCapacity:rows];
    NSFont *font = [NSFont monospacedSystemFontOfSize:14 weight:NSFontWeightRegular];
    for (NSUInteger row = 0; row < rows; row++) {
        NSMutableArray<NSTextField *> *rowFields = [NSMutableArray arrayWithCapacity:columns];
        for (NSUInteger column = 0; column < columns; column++) {
            NSTextField *field = [NSTextField labelWithString:@""];
            field.font = font;
            field.alignment = alignment;
            field.frame = NSMakeRect(column * (cellSize.width + intercellSize.width),
                                     row * (cellSize.height + intercellSize.height),
                                     cellSize.width,
                                     cellSize.height);
            [self addSubview:field];
            [rowFields addObject:field];
        }
        [cells addObject:rowFields];
    }
}

- (void)setStringValue:(NSString *)value atRow:(NSUInteger)row column:(NSUInteger)column
{
    NSParameterAssert(row < cells.count);
    NSParameterAssert(column < cells[row].count);
    cells[row][column].stringValue = value;
}

@end

@interface Chip8KeypadView : NSView

- (void)configureWithTarget:(id)target action:(SEL)action;

@end

@implementation Chip8KeypadView

- (BOOL)isFlipped
{
    return YES;
}

- (void)configureWithTarget:(id)target action:(SEL)action
{
    for (NSView *subview in self.subviews) {
        [subview removeFromSuperview];
    }

    const CGFloat keySize = 48.0;
    const CGFloat spacing = 10.0;
    for (NSUInteger column = 0; column < 8; column++) {
        for (NSUInteger row = 0; row < 2; row++) {
            NSUInteger key = column + (row * 8);
            NSButton *button = [NSButton buttonWithTitle:[NSString stringWithFormat:@"%X", (unsigned int)key]
                                                  target:target
                                                  action:action];
            button.buttonType = NSButtonTypePushOnPushOff;
            button.bezelStyle = NSBezelStyleShadowlessSquare;
            button.tag = (NSInteger)key;
            button.frame = NSMakeRect(column * (keySize + spacing),
                                      row * (keySize + spacing),
                                      keySize,
                                      keySize);
            [button sendActionOn:NSEventMaskLeftMouseDown | NSEventMaskLeftMouseUp];
            [self addSubview:button];
        }
    }
}

@end


@implementation AppDelegate {
    Chip8Emulator *em;
    NSPanel *statePanel;
}

- (void)applicationDidFinishLaunching:(NSNotification *)aNotification
{
    [self.window setDelegate:self];
    
    [self.menuProgramRun setEnabled:NO];
    [self.menuProgramStep setEnabled:NO];
    [self.menuProgramStop setEnabled:NO];
    [self.menuProgramReset setEnabled:NO];
    [self.tbRun setEnabled:NO];
    [self.tbStep setEnabled:NO];
    [self.tbStop setEnabled:NO];
    [self.tbReset setEnabled:NO];
    
    [self.keypadView configureWithTarget:self action:@selector(keyPressed:)];
    [self.stateProgGrid configureRows:1 columns:5
                             cellSize:NSMakeSize(50, 25)
                        intercellSize:NSMakeSize(4, 0)
                            alignment:NSTextAlignmentCenter];
    [self.stateRegGrid configureRows:4 columns:4
                            cellSize:NSMakeSize(27, 25)
                       intercellSize:NSMakeSize(33, 7)
                           alignment:NSTextAlignmentCenter];
    [self.stateKeyGrid configureRows:4 columns:4
                            cellSize:NSMakeSize(27, 25)
                       intercellSize:NSMakeSize(33, 8)
                           alignment:NSTextAlignmentCenter];
    [self.stateStackLabelGrid configureRows:9 columns:1
                                   cellSize:NSMakeSize(26, 25)
                              intercellSize:NSMakeSize(0, 7)
                                  alignment:NSTextAlignmentRight];
    [self.stateStackValueGrid configureRows:9 columns:1
                                   cellSize:NSMakeSize(42, 25)
                              intercellSize:NSMakeSize(0, 7)
                                  alignment:NSTextAlignmentLeft];

    statePanel = [[NSPanel alloc] initWithContentRect:self.stateContentView.bounds
                                            styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                                              backing:NSBackingStoreBuffered
                                                defer:NO];
    statePanel.title = @"Chip8 State";
    statePanel.delegate = self;
    [statePanel setContentView:self.stateContentView];
    
    [self.labelCycleOverflow setHidden:YES];
    
    em = [[Chip8Emulator alloc] initWithDelegate:self];
}

#pragma mark - NSWindow Delegates

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    return YES;
}

- (void)windowWillClose:(NSNotification *)notification {
    if (notification.object == statePanel) {
        [self.menuViewToggleState setState:NSControlStateValueOff];
        return;
    }

    if ([em running]) {
        [em stop];
    }
    [statePanel orderOut:self];
}

#pragma mark - IB Actions

- (IBAction)open:(id)sender {
    NSOpenPanel* openPanel = [NSOpenPanel openPanel];
    
    openPanel.title = @"Choose a Chip8 Program file";
    openPanel.showsHiddenFiles = NO;
    openPanel.canChooseDirectories = NO;
    openPanel.canCreateDirectories = NO;
    openPanel.allowsMultipleSelection = NO;
    UTType *programType = [UTType typeWithFilenameExtension:@"ch8"];
    if (programType == nil) {
        [NSException raise:NSInternalInconsistencyException format:@"Unable to create a file type for .ch8 programs"];
    }
    openPanel.allowedContentTypes = @[programType];
    
    BOOL wasRunning = NO;
    if ([em running]) {
        wasRunning = YES;
        [em stop];
    }
    
    [openPanel beginSheetModalForWindow:self.window completionHandler:^(NSInteger result) {
        if (result == NSModalResponseOK) {
            NSURL *selection = openPanel.URLs[0];
            NSString* path = [selection.path stringByResolvingSymlinksInPath];
            NSData *theProgram = [NSData dataWithContentsOfFile:path];
            [self->em load:theProgram];
            
            dispatch_async(dispatch_get_main_queue(), ^{
                NSString *fileName = [[path lastPathComponent] stringByDeletingPathExtension];
                [self.window setTitle:[NSString stringWithFormat:@"Chip8 - %@", fileName]];
                
                [self.gfxView clear];
                
                [self.menuProgramRun setEnabled:YES];
                [self.menuProgramStep setEnabled:YES];
                [self.menuProgramStop setEnabled:NO];
                [self.menuProgramReset setEnabled:YES];
                [self.tbRun setEnabled:YES];
                [self.tbStep setEnabled:YES];
                [self.tbStop setEnabled:NO];
                [self.tbReset setEnabled:YES];
            });
        }
        else {
            if (wasRunning) {
                dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND, 0), ^{
                    [self->em run];
                });
            }
        }
    }];
}

- (IBAction)toggleState:(id)sender {
    if (statePanel.isVisible) {
        [statePanel orderOut:self];
        [self.menuViewToggleState setState:NSControlStateValueOff];
    }
    else {
        [statePanel setFrameTopLeftPoint:NSMakePoint(NSMaxX(self.window.frame), NSMaxY(self.window.frame))];
        [statePanel makeKeyAndOrderFront:self];
        [self.menuViewToggleState setState:NSControlStateValueOn];
    }
}

- (IBAction)run:(id)sender {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND, 0), ^{
        [self->em run];
    });
}

- (IBAction)step:(id)sender {
    [em step];
}

- (IBAction)stop:(id)sender {
    [em stop];
}

- (IBAction)reset:(id)sender {
    [em reset];
}

- (IBAction)speedChanged:(id)sender {
    [em setClockSpeedHz:[sender integerValue]];
}

- (IBAction)keyPressed:(id)sender {
    NSButton *selectedButton = sender;
    uint8_t button = (uint8_t)selectedButton.tag;
    
    if ([selectedButton state] == NSControlStateValueOn) {
        [em buttonPress:button];
    }
    else {
        [em buttonRelease:button];
    }
    
    [selectedButton setState:NSControlStateValueOff];
}

#pragma mark - Chip8 Emulator Delegates

- (BOOL)chip8StartRequested {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.menuProgramRun setEnabled:NO];
        [self.menuProgramStep setEnabled:NO];
        [self.menuProgramStop setEnabled:YES];
        [self.menuProgramReset setEnabled:YES];
        [self.tbRun setEnabled:NO];
        [self.tbStep setEnabled:NO];
        [self.tbStop setEnabled:YES];
        [self.tbReset setEnabled:YES];
    });
    return YES;
}

- (void)chip8StartComplete {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.runningIndicator startAnimation:self];
    });
}

- (BOOL)chip8StopRequested {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.menuProgramRun setEnabled:YES];
        [self.menuProgramStep setEnabled:YES];
        [self.menuProgramStop setEnabled:NO];
        [self.menuProgramReset setEnabled:YES];
        [self.tbRun setEnabled:YES];
        [self.tbStep setEnabled:YES];
        [self.tbStop setEnabled:NO];
        [self.tbReset setEnabled:YES];
    });
    return YES;
}

- (void)chip8StopComplete {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.runningIndicator stopAnimation:self];
    });
}

- (void)chip8GFXPlotX:(uint8_t)x Y:(uint8_t)y Value:(uint8_t)value {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.gfxView plotAtX:x andY:y value:value];
    });
}

- (void)chip8Error:(Chip8ErrorId)errorId message:(NSString*)errorMessage {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.menuProgramRun setEnabled:YES];
        [self.menuProgramStep setEnabled:YES];
        [self.menuProgramStop setEnabled:NO];
        [self.menuProgramReset setEnabled:YES];
        [self.tbRun setEnabled:YES];
        [self.tbStep setEnabled:YES];
        [self.tbStop setEnabled:NO];
        [self.tbReset setEnabled:YES];
        
        NSAlert *alert = [[NSAlert alloc] init];
        [alert addButtonWithTitle:@"OK"];
        [alert setMessageText:[NSString stringWithFormat:@"Error: [%lu]-%@", errorId, errorMessage]];
        [alert setAlertStyle:NSAlertStyleWarning];
        [alert beginSheetModalForWindow:self.window completionHandler:nil];
    });
}

- (void)chip8CycleTimeOverflow:(double)theAmount {
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self.labelCycleOverflow isHidden] == YES) {
            [self.labelCycleOverflow setHidden:NO];
            
            dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, (int64_t)(500 * NSEC_PER_MSEC));
            dispatch_after(popTime, dispatch_get_main_queue(), ^(void){
                [self.labelCycleOverflow setHidden:YES];
            });
        }
    });
}

#pragma mark - Chip8 State Delegate

- (void)chip8State:(Chip8State *)theState {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.statePC setStringValue:[NSString stringWithFormat:@"%.4X", theState.pc]];
        
        for(int i=0; i<5; i++) {
            uint16_t address = theState.pc + (i - 2) * 2;
            if (address >= Chip8ProgramLocation && address <= Chip8MemorySize) {
                uint16_t value = theState.memory[address] << 8 | theState.memory[address + 1];
                [self.stateProgGrid setStringValue:[NSString stringWithFormat:@"%.4X", value] atRow:0 column:i];
            }
            else {
                [self.stateProgGrid setStringValue:@"----" atRow:0 column:i];
            }
        }
        
        for(int r=0; r<4; r++) {
            for(int c=0; c<4; c++) {
                uint8_t reg = r + (c * 4);
                [self.stateRegGrid setStringValue:[NSString stringWithFormat:@"%.2X", theState.v[reg]] atRow:r column:c];
            }
        }
        
        [self.stateRegI setStringValue:[NSString stringWithFormat:@"%.4X", theState.i]];
        
        for(int r=0; r<4; r++) {
            for(int c=0; c<4; c++) {
                uint8_t key = r + (c * 4);
                [self.stateKeyGrid setStringValue:[NSString stringWithFormat:@"%.2X", theState.keys[key]] atRow:r column:c];
            }
        }
        
        [self.stateDelay setStringValue:[NSString stringWithFormat:@"%.2X", theState.delay_timer]];
        [self.stateSound setStringValue:[NSString stringWithFormat:@"%.2X", theState.sound_timer]];
        
        for(int i=0; i<9; i++) {
            int pos = (int)theState.sp - (i + 1);
            if (pos >= 0) {
                [self.stateStackLabelGrid setStringValue:[NSString stringWithFormat:@"%X:", pos] atRow:i column:0];
                [self.stateStackValueGrid setStringValue:[NSString stringWithFormat:@"%.4X", theState.stack[pos]] atRow:i column:0];
            }
            else {
                [self.stateStackLabelGrid setStringValue:@"-:" atRow:i column:0];
                [self.stateStackValueGrid setStringValue:@"----" atRow:i column:0];
            }
        }
     });
}

@end
