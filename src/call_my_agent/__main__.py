#!/usr/bin/python3
#
# coding: utf-8
# Licence: GNU AGPLv3

""""""

from __future__ import annotations

import argparse
import os
import sys
import traceback

from argparse import RawTextHelpFormatter
from pathlib import Path
from typing import Any, Callable, Dict

from .docker import (
    DEFAULT_HARNESS,
    HARNESSES,
    get_mount_paths,
    run_agent,
    to_dockerfile,
)
from . import log

###########
# Classes #
###########


def doc(dic: Dict[str, Callable[..., Any]]) -> str:
    """Produce documentation for every command based on doc of each function"""
    doc_string = ""
    for name_cmd, func in dic.items():
        doc_string += f"{name_cmd}: {func.__doc__}\n\n"
    return doc_string


def run_cmd(args: argparse.Namespace) -> None:
    cwd = Path.cwd()
    run_agent(
        cwd=cwd,
        local=args.local,
        rebuild=args.rebuild,
        no_cache=args.no_cache,
        uid=args.uid,
        gid=args.gid,
        harness=args.harness,
        agent_args=args.agent_args,
        ports=args.ports,
    )


def gen_cmd(args: argparse.Namespace) -> None:
    print(to_dockerfile(get_mount_paths()))


def main() -> None:
    parent_parser = argparse.ArgumentParser(add_help=False)
    parent_parser.add_argument(
        "--local",
        action="store_true",
        help="Build and use a local Docker image instead of pulling the "
        "published image from ghcr.io",
    )
    parent_parser.add_argument(
        "--rebuild",
        action="store_true",
        help="Rebuild the local Docker image, refreshing the brew packages "
        "(implies --local; only the brew layer and later are invalidated, "
        "not the base image)",
    )
    parent_parser.add_argument(
        "--no-cache",
        action="store_true",
        help="Do not use cache when building the local image "
        "(implies --local; full rebuild)",
    )
    parent_parser.add_argument(
        "--uid",
        "-u",
        type=int,
        default=os.getuid(),
        help="User ID to use inside the locally built Docker image",
    )
    parent_parser.add_argument(
        "--gid",
        "-g",
        type=int,
        default=os.getgid(),
        help="Group ID to use inside the locally built Docker image",
    )
    parent_parser.add_argument(
        "--harness",
        choices=HARNESSES,
        default=DEFAULT_HARNESS,
        help="Coding agent harness to launch (default: opencode)",
    )
    parent_parser.add_argument(
        "--agent-args",
        nargs="*",
        help="Arguments to pass to the agent (prefix each time by append)",
    )
    parent_parser.add_argument(
        "--ports",
        "-p",
        nargs="*",
        type=int,
        default=[],
        help="Ports to publish from the container to the host, "
        "skipping any port already in use on the host",
    )

    parser = argparse.ArgumentParser(
        formatter_class=RawTextHelpFormatter, parents=[parent_parser]
    )
    parser.set_defaults(func=run_cmd)

    subparsers = parser.add_subparsers(
        dest="command", help="Command to execute (default: run)"
    )

    run_parser = subparsers.add_parser(
        "run", parents=[parent_parser], help="Run the agent (default)"
    )
    run_parser.set_defaults(func=run_cmd)

    gen_parser = subparsers.add_parser(
        "gen-dockerfile",
        help="Output the Dockerfile to stdout. Recommended usage:\n%(prog)s > Dockerfile",
    )
    gen_parser.set_defaults(func=gen_cmd)

    args = parser.parse_args()

    try:
        args.func(args)
    except Exception as e:
        log.error(f"Error running agent: {e}")
        traceback.print_exc()
        sys.exit(1)


########
# Main #
########

if __name__ == "__main__":
    if "gen-dockerfile" not in sys.argv:
        print("#" * 80)
    main()
