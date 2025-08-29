unit module App::ArchiGram::DataLoader::JSON;

use JSON::Fast;
use App::ArchiGram::DataLoader::Role :ALL;
use App::ArchiGram::Palette :ALL;
use App::ArchiGram::Diagram :ALL;

=begin pod

=head1 NAME

App::ArchiGram::DataLoader::JSON - JSON format data loader implementation

=head1 DESCRIPTION

Implementation of the DataLoader role for loading and saving palettes and diagrams
in JSON format using JSON::Fast.

=end pod

#| JSON format data loader
class JSONLoader does DataLoader is export {
    
    method supported-extensions() returns Array[Str] {
        Array[Str].new('json');
    }
    
    method can-handle(Str $source) returns Bool {
        return $source.IO.extension eq 'json' || $source.ends-with('.json');
    }
    
    method load-palette(Str $source) returns Palette {
        unless $source.IO.e {
            die "Palette file not found: $source";
        }
        
        my $json-data = from-json($source.IO.slurp);
        
        # Validate required fields
        unless $json-data<id> && $json-data<name> {
            die "Invalid palette format: missing required fields 'id' or 'name'";
        }
        
        my $palette = Palette.new(
            id => $json-data<id>,
            name => $json-data<name>,
            description => $json-data<description> // '',
            version => $json-data<version> // '1.0.0',
            metadata => $json-data<metadata> // {}
        );
        
        # Load elements
        if $json-data<elements>:exists {
            for $json-data<elements>.list -> $elem-data {
                my $element = self!parse-element($elem-data);
                $palette.add-element($element);
            }
        }
        
        return $palette;
    }
    
    method load-diagram(Str $source) returns Diagram {
        unless $source.IO.e {
            die "Diagram file not found: $source";
        }
        
        my $json-data = from-json($source.IO.slurp);
        
        # Validate required fields
        unless $json-data<id> && $json-data<name> {
            die "Invalid diagram format: missing required fields 'id' or 'name'";
        }
        
        my $diagram = Diagram.new(
            id => $json-data<id>,
            name => $json-data<name>,
            description => $json-data<description> // '',
            version => $json-data<version> // '1.0.0',
            width => ($json-data<width> // 800).Rat,
            height => ($json-data<height> // 600).Rat,
            palette-refs => $json-data<palette-refs> // [],
            style => $json-data<style> // {},
            metadata => $json-data<metadata> // {}
        );
        
        # Load layout if present
        if $json-data<layout>:exists {
            my $layout-data = $json-data<layout>;
            $diagram.layout = Layout.new(
                type => $layout-data<type> // 'manual',
                spacing-x => ($layout-data<spacing-x> // 150).Rat,
                spacing-y => ($layout-data<spacing-y> // 100).Rat,
                direction => $layout-data<direction> // 'top-down',
                auto-route => $layout-data<auto-route> // True,
                options => $layout-data<options> // {}
            );
        }
        
        # Load instances
        if $json-data<instances>:exists {
            for $json-data<instances>.list -> $inst-data {
                my $instance = self!parse-element-instance($inst-data);
                $diagram.add-instance($instance);
            }
        }
        
        # Load flows
        if $json-data<flows>:exists {
            for $json-data<flows>.list -> $flow-data {
                my $flow = self!parse-flow($flow-data);
                $diagram.add-flow($flow);
            }
        }
        
        return $diagram;
    }
    
    method save-palette(Palette $palette, Str $destination) returns Bool {
        my %data = 
            id => $palette.id,
            name => $palette.name,
            description => $palette.description,
            version => $palette.version,
            metadata => $palette.metadata,
            elements => $palette.elements.map({ self!serialize-element($_) }).Array
        ;
        
        try {
            $destination.IO.spurt(to-json(%data, :pretty));
            return True;
        }
        CATCH {
            default {
                warn "Failed to save palette to $destination: $_";
                return False;
            }
        }
    }
    
    method save-diagram(Diagram $diagram, Str $destination) returns Bool {
        my %data =
            id => $diagram.id,
            name => $diagram.name,
            description => $diagram.description,
            version => $diagram.version,
            width => $diagram.width,
            height => $diagram.height,
            palette-refs => $diagram.palette-refs,
            style => $diagram.style,
            metadata => $diagram.metadata,
            layout => {
                type => $diagram.layout.type,
                spacing-x => $diagram.layout.spacing-x,
                spacing-y => $diagram.layout.spacing-y,
                direction => $diagram.layout.direction,
                auto-route => $diagram.layout.auto-route,
                options => $diagram.layout.options
            },
            instances => $diagram.instances.map({ self!serialize-element-instance($_) }).Array,
            flows => $diagram.flows.map({ self!serialize-flow($_) }).Array
        ;
        
        try {
            $destination.IO.spurt(to-json(%data, :pretty));
            return True;
        }
        CATCH {
            default {
                warn "Failed to save diagram to $destination: $_";
                return False;
            }
        }
    }
    
    method !parse-element($elem-data) returns Element {
        my $element = Element.new(
            id => $elem-data<id>,
            name => $elem-data<name>,
            type => $elem-data<type>,
            description => $elem-data<description> // '',
            width => ($elem-data<width> // 100).Rat,
            height => ($elem-data<height> // 60).Rat,
            shape => $elem-data<shape> // 'rectangle',
            color => $elem-data<color> // '#e1e4e8',
            border-color => $elem-data<border-color> // '#586069',
            border-width => ($elem-data<border-width> // 1).Rat,
            text-color => $elem-data<text-color> // '#24292e',
            icon => $elem-data<icon> // Str,
            metadata => $elem-data<metadata> // {}
        );
        
        # Load connection points
        if $elem-data<connection-points>:exists {
            for $elem-data<connection-points>.list -> $cp-data {
                my $cp = ConnectionPoint.new(
                    id => $cp-data<id>,
                    name => $cp-data<name>,
                    x => $cp-data<x>.Rat,
                    y => $cp-data<y>.Rat,
                    direction => $cp-data<direction> // 'any',
                    type => $cp-data<type> // 'default'
                );
                $element.add-connection-point($cp);
            }
        }
        
        return $element;
    }
    
    method !parse-element-instance($inst-data) returns ElementInstance {
        return ElementInstance.new(
            id => $inst-data<id>,
            element-id => $inst-data<element-id>,
            palette-id => $inst-data<palette-id>,
            x => ($inst-data<x> // 0).Rat,
            y => ($inst-data<y> // 0).Rat,
            scale => ($inst-data<scale> // 1.0).Rat,
            rotation => ($inst-data<rotation> // 0).Rat,
            label => $inst-data<label>,
            style-overrides => $inst-data<style-overrides> // {},
            metadata => $inst-data<metadata> // {}
        );
    }
    
    method !parse-flow($flow-data) returns Flow {
        return Flow.new(
            id => $flow-data<id>,
            name => $flow-data<name> // $flow-data<label>,
            from-instance => $flow-data<from-instance>,
            from-port => $flow-data<from-port>,
            to-instance => $flow-data<to-instance>,
            to-port => $flow-data<to-port>,
            type => $flow-data<type> // 'default',
            direction => $flow-data<direction> // 'forward',
            style => $flow-data<style> // 'solid',
            color => $flow-data<color> // '#586069',
            width => ($flow-data<width> // 2).Rat,
            label => $flow-data<label>,
            arrow-style => $flow-data<arrow-style> // 'arrow',
            waypoints => $flow-data<waypoints> // [],
            metadata => $flow-data<metadata> // {}
        );
    }
    
    method !serialize-element(Element $element) {
        return {
            id => $element.id,
            name => $element.name,
            type => $element.type,
            description => $element.description,
            width => $element.width,
            height => $element.height,
            shape => $element.shape,
            color => $element.color,
            border-color => $element.border-color,
            border-width => $element.border-width,
            text-color => $element.text-color,
            icon => $element.icon,
            connection-points => $element.connection-points.map({
                {
                    id => .id,
                    name => .name,
                    x => .x,
                    y => .y,
                    direction => .direction,
                    type => .type
                }
            }).Array,
            metadata => $element.metadata
        };
    }
    
    method !serialize-element-instance(ElementInstance $instance) {
        return {
            id => $instance.id,
            element-id => $instance.element-id,
            palette-id => $instance.palette-id,
            x => $instance.x,
            y => $instance.y,
            scale => $instance.scale,
            rotation => $instance.rotation,
            label => $instance.label,
            style-overrides => $instance.style-overrides,
            metadata => $instance.metadata
        };
    }
    
    method !serialize-flow(Flow $flow) {
        return {
            id => $flow.id,
            name => $flow.name,
            from-instance => $flow.from-instance,
            from-port => $flow.from-port,
            to-instance => $flow.to-instance,
            to-port => $flow.to-port,
            type => $flow.type,
            direction => $flow.direction,
            style => $flow.style,
            color => $flow.color,
            width => $flow.width,
            label => $flow.label,
            arrow-style => $flow.arrow-style,
            waypoints => $flow.waypoints,
            metadata => $flow.metadata
        };
    }
}
