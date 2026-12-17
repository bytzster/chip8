//
//  GFXView.m
//  Chip8GUI
//
//  Created by Joel Reed on 2/25/14.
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

#import "GFXView.h"

#include <math.h>
#include <stdlib.h>
#include <string.h>

static const CGFloat PIXELS_PER_POINT = 8.0;

@implementation GFXView {
    uint8_t *gfx;
}

- (id)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        [self initializeGraphics];
    }
    return self;
}

- (id)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        [self initializeGraphics];
    }
    return self;
}

- (void)initializeGraphics
{
    gfx = calloc(Chip8GraphicsWidth * Chip8GraphicsHeight, sizeof(*gfx));
    if (gfx == NULL) {
        [NSException raise:NSMallocException format:@"Unable to allocate the CHIP-8 display buffer"];
    }
}

- (void)clear
{
    memset(gfx, 0, Chip8GraphicsWidth * Chip8GraphicsHeight * sizeof(*gfx));
    [self setNeedsDisplay:YES];
}

- (void)plotAtX:(uint8_t)x andY:(uint8_t)y value:(uint8_t)value
{
    if (x >= Chip8GraphicsWidth || y >= Chip8GraphicsHeight) {
        return;
    }

    gfx[x + (Chip8GraphicsWidth * y)] = value;
    NSRect dirtyRect = NSMakeRect(x * PIXELS_PER_POINT, y * PIXELS_PER_POINT, PIXELS_PER_POINT, PIXELS_PER_POINT);
    [self setNeedsDisplayInRect:dirtyRect];
}

- (BOOL)isFlipped
{
    return YES;
}

- (void)drawRect:(NSRect)dirtyRect
{
    CGContextRef context = [[NSGraphicsContext currentContext] CGContext];
    NSInteger minX = MAX(0, (NSInteger)floor(NSMinX(dirtyRect) / PIXELS_PER_POINT));
    NSInteger minY = MAX(0, (NSInteger)floor(NSMinY(dirtyRect) / PIXELS_PER_POINT));
    NSInteger maxX = MIN(Chip8GraphicsWidth, (NSInteger)ceil(NSMaxX(dirtyRect) / PIXELS_PER_POINT));
    NSInteger maxY = MIN(Chip8GraphicsHeight, (NSInteger)ceil(NSMaxY(dirtyRect) / PIXELS_PER_POINT));

    for (NSInteger y = minY; y < maxY; y++) {
        for (NSInteger x = minX; x < maxX; x++) {
            uint8_t pixelValue = gfx[x + (Chip8GraphicsWidth * y)];
            CGFloat color = pixelValue > 0 ? 1.0 : 0.0;
            CGContextSetRGBFillColor(context, color, color, color, 1.0);
            CGRect pixelRect = CGRectMake(x * PIXELS_PER_POINT, y * PIXELS_PER_POINT, PIXELS_PER_POINT, PIXELS_PER_POINT);
            CGContextFillRect(context, pixelRect);
        }
    }
}

- (void)dealloc
{
    free(gfx);
}

@end
