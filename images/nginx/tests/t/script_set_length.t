#!/usr/bin/perl

# Copyright 2026 The Kubernetes Authors.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Regression test for 67_nginx-1.27.1-script_complex_value_end.patch: a value
# that evaluates shorter than its predicted length must not carry
# uninitialized bytes.

use warnings;
use strict;

use Test::More;

use Test::Nginx qw/ :DEFAULT http_content /;

select STDERR; $| = 1;
select STDOUT; $| = 1;

my $t = Test::Nginx->new()->has(qw/http map rewrite/)->plan(2);

$t->write_file_expand('nginx.conf', <<'EOF');

%%TEST_GLOBALS%%

daemon off;

events {
}

http {
    %%TEST_GLOBALS_HTTP%%

    map $uri $foo {
        ~^/[a-z]+/(?<bar>[0-9]).*$ $bar;
    }

    server {
        listen       127.0.0.1:8080;
        server_name  localhost;

        location ~ ^/return/(?<bar>[0-9]*)[a-z]*$ {
            return 200 "$1:$foo";
        }

        location ~ ^/set/(?<bar>[0-9]*)[a-z]*$ {
            set $qux "$1:$foo";
            return 200 $qux;
        }
    }
}

EOF

$t->run();

is(http_content(http_get('/return/1234abcd')), '1:1', 'return, short value');
is(http_content(http_get('/set/1234abcd')), '1:1', 'set, short value');
