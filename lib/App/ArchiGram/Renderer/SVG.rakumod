unit module App::ArchiGram::Renderer::SVG;

use App::ArchiGram::Palette :ALL;
use App::ArchiGram::Diagram :ALL;

=begin pod

=head1 NAME

App::ArchiGram::Renderer::SVG - SVG output renderer for architecture diagrams

=head1 DESCRIPTION

This module provides functionality to render diagrams as SVG (Scalable Vector Graphics)
output, including elements positioning, styling, and flow connections.

=end pod

#| SVG renderer for architecture diagrams
class SVGRenderer is export {
    has %.palettes;  # Loaded palettes by ID
    has Bool $.debug = False;
    has Str $.font-family = 'Arial, sans-serif';
    has Rat $.font-size = 12.0;
    
    method add-palette(Palette $palette) {
        %!palettes{$palette.id} = $palette;
    }
    
    method render-diagram(Diagram $diagram, Str $output-file?) returns Str {
        my @svg-parts;
        
        # SVG header
        @svg-parts.push(self!svg-header($diagram));
        
        # Add definitions for reusable elements (gradients, patterns, etc.)
        @svg-parts.push(self!svg-definitions());
        
        # Render element instances
        for $diagram.instances -> $instance {
            @svg-parts.push(self!render-element-instance($instance, $diagram));
        }
        
        # Render flows
        for $diagram.flows -> $flow {
            @svg-parts.push(self!render-flow($flow, $diagram));
        }
        
        # Add debug information if enabled
        if $.debug {
            @svg-parts.push(self!render-debug-info($diagram));
        }
        
        # SVG footer
        @svg-parts.push('</svg>');
        
        my $svg-content = @svg-parts.join("\n");
        
        # Save to file if specified
        if $output-file {
            try {
                $output-file.IO.spurt($svg-content);
            }
            CATCH {
                default {
                    warn "Failed to write SVG to $output-file: $_";
                }
            }
        }
        
        return $svg-content;
    }
    
    method !svg-header(Diagram $diagram) returns Str {
        return qq:to/SVG/;
        <?xml version=\"1.0\" encoding=\"UTF-8\"?>
        <svg xmlns=\"http://www.w3.org/2000/svg\" 
             xmlns:xlink=\"http://www.w3.org/1999/xlink\"
             width=\"{$diagram.width}\" 
             height=\"{$diagram.height}\" 
             viewBox=\"0 0 {$diagram.width} {$diagram.height}\">
          <title>{$diagram.name}</title>
          <desc>{$diagram.description}</desc>
        SVG
    }
    
    method !svg-definitions() returns Str {
        return q:to/DEFS/;
          <defs>
            <!-- Arrow markers -->
            <marker id=\"arrow\" markerWidth=\"10\" markerHeight=\"10\" 
                    refX=\"9\" refY=\"3\" orient=\"auto\" markerUnits=\"strokeWidth\">
              <path d=\"M0,0 L0,6 L9,3 z\" fill=\"#586069\"/>
            </marker>
            <marker id=\"diamond\" markerWidth=\"10\" markerHeight=\"10\" 
                    refX=\"5\" refY=\"5\" orient=\"auto\" markerUnits=\"strokeWidth\">
              <path d=\"M0,5 L5,0 L10,5 L5,10 z\" fill=\"none\" stroke=\"#586069\" stroke-width=\"1\"/>
            </marker>
            <!-- Gradients -->
            <linearGradient id=\"defaultGradient\" x1=\"0%\" y1=\"0%\" x2=\"0%\" y2=\"100%\">
              <stop offset=\"0%\" style=\"stop-color:#f6f8fa;stop-opacity:1\" />
              <stop offset=\"100%\" style=\"stop-color:#e1e4e8;stop-opacity:1\" />
            </linearGradient>
          </defs>
        DEFS
    }
    
    method !render-element-instance(ElementInstance $elem-instance, Diagram $diagram) returns Str {
        my $element = self!get-element($elem-instance.element-id, $elem-instance.palette-id);
        unless $element {
            warn "Element {$elem-instance.element-id} not found in palette {$elem-instance.palette-id}";
            return '';
        }
        
        my $x = $elem-instance.x;
        my $y = $elem-instance.y;
        my $width = $element.width * $elem-instance.scale;
        my $height = $element.height * $elem-instance.scale;
        
        # Apply style overrides
        my $color = $elem-instance.style-overrides<color> // $element.color;
        my $border-color = $elem-instance.style-overrides<border-color> // $element.border-color;
        my $text-color = $elem-instance.style-overrides<text-color> // $element.text-color;
        
        my @parts;
        @parts.push("  <g id=\"{$elem-instance.id}\" class=\"element-instance\">");
        
        # Render shape based on element type
        given $element.shape {
            when 'rectangle' {
                @parts.push("    <rect x=\"$x\" y=\"$y\" width=\"$width\" height=\"$height\"");
                @parts.push("          fill=\"$color\" stroke=\"$border-color\" stroke-width=\"{$element.border-width}\"/>");
            }
            when 'circle' {
                my $cx = $x + $width / 2;
                my $cy = $y + $height / 2;
                my $r = min($width, $height) / 2;
                @parts.push("    <circle cx=\"$cx\" cy=\"$cy\" r=\"$r\"");
                @parts.push("            fill=\"$color\" stroke=\"$border-color\" stroke-width=\"{$element.border-width}\"/>");
            }
            when 'diamond' {
                my $cx = $x + $width / 2;
                my $cy = $y + $height / 2;
                my $path = "M$cx,{$y} L{$x + $width},$cy L$cx,{$y + $height} L$x,$cy Z";
                @parts.push("    <path d=\"$path\"");
                @parts.push("          fill=\"$color\" stroke=\"$border-color\" stroke-width=\"{$element.border-width}\"/>");
            }
        }
        
        # Add text label
        my $label = $elem-instance.label // $element.name;
        my $text-x = $x + $width / 2;
        my $text-y = $y + $height / 2 + $.font-size / 3;
        
        @parts.push("    <text x=\"$text-x\" y=\"$text-y\" text-anchor=\"middle\" ");
        @parts.push("          font-family=\"$.font-family\" font-size=\"$.font-size\" fill=\"$text-color\">");
        @parts.push("      $label");
        @parts.push('    </text>');
        
        # Add connection points if in debug mode
        if $.debug {
            for $element.connection-points -> $cp {
                my $cp-x = $x + $cp.x * $width;
                my $cp-y = $y + $cp.y * $height;
                @parts.push("    <circle cx=\"$cp-x\" cy=\"$cp-y\" r=\"3\" fill=\"red\" opacity=\"0.7\"/>");
                @parts.push("    <text x=\"{$cp-x + 5}\" y=\"{$cp-y - 5}\" font-size=\"10\" fill=\"red\">{$cp.id}</text>");
            }
        }
        
        @parts.push('  </g>');
        
        return @parts.join("\n");
    }
    
    method !render-flow(Flow $flow, Diagram $diagram) returns Str {
        my $from-instance = $diagram.get-instance($flow.from-instance);
        my $to-instance = $diagram.get-instance($flow.to-instance);
        
        unless $from-instance && $to-instance {
            warn "Flow {$flow.id}: invalid instance references";
            return '';
        }
        
        my ($from-x, $from-y) = self!get-connection-point($from-instance, $flow.from-port);
        my ($to-x, $to-y) = self!get-connection-point($to-instance, $flow.to-port);
        
        my @parts;
        @parts.push("  <g id=\"{$flow.id}\" class=\"flow\">");
        
        # Simple straight line for now (could be enhanced with routing)
        my $stroke-dasharray = '';
        given $flow.style {
            when 'dashed' { $stroke-dasharray = ' stroke-dasharray=\"5,5\"' }
            when 'dotted' { $stroke-dasharray = ' stroke-dasharray=\"2,2\"' }
        }
        
        my $marker = '';
        if $flow.arrow-style ne 'none' {
            $marker = " marker-end=\"url(#{$flow.arrow-style})\"";
        }
        
        @parts.push("    <line x1=\"$from-x\" y1=\"$from-y\" x2=\"$to-x\" y2=\"$to-y\"");
        @parts.push("          stroke=\"{$flow.color}\" stroke-width=\"{$flow.width}\"$stroke-dasharray$marker/>");
        
        # Add flow label if present
        if $flow.label {
            my $mid-x = ($from-x + $to-x) / 2;
            my $mid-y = ($from-y + $to-y) / 2;
            @parts.push("    <text x=\"$mid-x\" y=\"$mid-y\" text-anchor=\"middle\" ");
            @parts.push("          font-family=\"$.font-family\" font-size=\"{$.font-size * 0.8}\" fill=\"{$flow.color}\">");
            @parts.push("      {$flow.label}");
            @parts.push("    </text>");
        }
        
        @parts.push("  </g>");
        
        return @parts.join("\n");
    }
    
    method !render-debug-info(Diagram $diagram) returns Str {
        my @parts;
        @parts.push('  <!-- Debug Information -->');
        @parts.push('  <g id=\"debug-info\" opacity=\"0.5\">');
        
        # Grid lines
        for 0, 50 ... $diagram.width -> $x {
            @parts.push("    <line x1=\"$x\" y1=\"0\" x2=\"$x\" y2=\"{$diagram.height}\" stroke=\"#ddd\" stroke-width=\"0.5\"/>");
        }
        for 0, 50 ... $diagram.height -> $y {
            @parts.push("    <line x1=\"0\" y1=\"$y\" x2=\"{$diagram.width}\" y2=\"$y\" stroke=\"#ddd\" stroke-width=\"0.5\"/>");
        }
        
        @parts.push('  </g>');
        return @parts.join("\n");
    }
    
    method !get-element(Str $element-id, Str $palette-id) returns Element {
        my $palette = %!palettes{$palette-id};
        return $palette ?? $palette.get-element($element-id) !! Element;
    }
    
    method !get-connection-point(ElementInstance $instance, Str $port-id?) returns List {
        my $element = self!get-element($instance.element-id, $instance.palette-id);
        
        # Default to center if no connection point specified
        unless $port-id && $element {
            return ($instance.x + $element.width * $instance.scale / 2,
                   $instance.y + $element.height * $instance.scale / 2);
        }
        
        my $cp = $element.get-connection-point($port-id);
        unless $cp {
            # Default to center if connection point not found
            return ($instance.x + $element.width * $instance.scale / 2,
                   $instance.y + $element.height * $instance.scale / 2);
        }
        
        # Calculate absolute position
        my $abs-x = $instance.x + $cp.x * $element.width * $instance.scale;
        my $abs-y = $instance.y + $cp.y * $element.height * $instance.scale;
        
        return ($abs-x, $abs-y);
    }
}
