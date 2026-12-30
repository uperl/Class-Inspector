# Regression for #2: loaded() must also work with restricted symbol tables.
use strict;
use warnings;
use Test::More;
use Class::Inspector ();
use Class::Inspector::Functions ();

plan skip_all => 'test requires Hash::Util with hash locking'
  unless eval {
    require Hash::Util;
    Hash::Util->can('lock_ref_keys') && Hash::Util->can('unlock_ref_keys');
  };
plan tests => 35;

{
  package RestrictedClass::Empty;

  package RestrictedClass::Version;
  our $VERSION = 0;

  package RestrictedClass::Inheritance;
  our @ISA = ('Class::Inspector');

  package RestrictedClass::Code;
  sub example { 1 }

  package RestrictedClass::OnlyInc;

  package RestrictedClass::EmptySymbols;
  our $VERSION;
  our @ISA = ();

  package RestrictedClass::CodeWithEmptySymbols;
  our $VERSION;
  our @ISA = ();
  sub example { 1 }
}

# Only the INC fallback should recognize this class as loaded.
local $INC{'RestrictedClass/OnlyInc.pm'} = 'test';

foreach my $case (
  [ 'Empty',                '' ],
  [ 'Version',               1 ],
  [ 'Inheritance',           1 ],
  [ 'Code',                  1 ],
  [ 'OnlyInc',               1 ],
  [ 'EmptySymbols',         '' ],
  [ 'CodeWithEmptySymbols',  1 ],
) {
  my ($class, $expected) = @$case;
  $class = "RestrictedClass::$class";
  no strict 'refs';
  my $stash = \%{"${class}::"};
  my @keys = sort keys %$stash;
  Hash::Util::lock_ref_keys($stash);

  my $rv = eval { Class::Inspector->loaded($class) };
  is( $@, '', "$class: method does not throw" );
  is( $rv, $expected, "$class: method detects loaded state" );

  $rv = eval { Class::Inspector::Functions::loaded($class) };
  is( $@, '', "$class: function does not throw" );
  is( $rv, $expected, "$class: function detects loaded state" );
  is_deeply( [ sort keys %$stash ], \@keys, "$class: stash keys unchanged" );

  Hash::Util::unlock_ref_keys($stash);
}
