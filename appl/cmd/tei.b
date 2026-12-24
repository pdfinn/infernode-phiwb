implement Tei;

#
# phil/tei [file] - a TEI edition (Perseus's of Plato and Aristotle) as
# plain text with its places: what the edition is, in # lines, then a
# line for each passage it marks, the place and the words, a tab between:
#
#	# Plato, Republic, Paul Shorey (translator)
#	514a	Next, said I, compare our nature in respect of education ...
#
# A place is a Stephanus section (514a) or a Bekker page, column and
# line (1003a21).  An editor's notes, headings, references and the names
# of speakers are not the author's words and are left out, as is
# anything before the first place.  With no file, standard input.
#

include "sys.m";
	sys: Sys;
include "draw.m";
include "bufio.m";
	bufio: Bufio;
	Iobuf: import bufio;
include "xml.m";
	xml: Xml;
	Parser, Item, Attributes: import xml;

Tei: module
{
	init:	fn(nil: ref Draw->Context, args: list of string);
};

out: ref Iobuf;
page, place: string;
text: string;		# since the place
author, title, editor, role, licence: string;
places := 0;

init(nil: ref Draw->Context, args: list of string)
{
	sys = load Sys Sys->PATH;
	bufio = load Bufio Bufio->PATH;
	xml = load Xml Xml->PATH;
	if(bufio == nil || xml == nil)
		fatal(sys->sprint("cannot load: %r"));
	if((e := xml->init()) != nil)
		fatal(e);
	args = tl args;
	if(args != nil && tl args != nil) {
		sys->fprint(sys->fildes(2), "usage: phil/tei [file]\n");
		raise "fail:usage";
	}
	name := "standard input";
	b: ref Iobuf;
	if(args != nil) {
		name = hd args;
		b = bufio->open(name, Bufio->OREAD);
	} else
		b = bufio->fopen(sys->fildes(0), Bufio->OREAD);
	if(b == nil)
		fatal(sys->sprint("cannot open %s: %r", name));
	(p, err) := xml->fopen(b, name, nil, nil);
	if(p == nil)
		fatal(err);
	out = bufio->fopen(sys->fildes(1), Bufio->OWRITE);
	walk(p, "", 0);
	put();
	out.flush();
	if(places == 0)
		fatal(name + ": no place is marked in it");
}

# what is inside an element: head within the header, body within the text
walk(p: ref Parser, within: string, depth: int)
{
	if(depth > 200)
		fatal("elements nested too deep");
	while((i := p.next()) != nil)
		pick t := i {
		Error =>
			fatal(sys->sprint("%s:%d: %s", t.loc.systemid, t.loc.line, t.msg));
		Text =>
			if(within == "body") {
				if(t.ws1)
					text += " ";
				text += t.ch;
				if(t.ws2)
					text += " ";
			}
		Tag =>
			inside := within;
			case t.name {
			"teiHeader" =>	inside = "header";
			"titleStmt" =>
				if(within == "header" && title == nil) {
					header(p);
					continue;
				}
			"licence" or "license" =>
				if(licence == nil)
					licence = t.attrs.get("target");
			"body" =>
				if(within != "header") {
					heading();
					inside = "body";
				}
			"milestone" =>
				if(within == "body")
					milestone(t.attrs.get("unit"), t.attrs.get("n"));
			"note" or "head" or "label" or "bibl" or "speaker" or "del" =>
				if(within == "body")
					continue;
			"p" or "l" or "lb" or "div" or "said" or "item" or "gap" =>
				if(within == "body")
					text += " ";
			}
			p.down();
			walk(p, inside, depth + 1);
			p.up();
		}
}

# the work's title, author and editor or translator
header(p: ref Parser)
{
	p.down();
	while((i := p.next()) != nil)
		pick t := i {
		Tag =>
			case t.name {
			"title" =>
				if(title == nil)
					title = words(p);
			"author" =>
				if(author == nil)
					author = words(p);
			"editor" =>
				if(editor == nil) {
					role = t.attrs.get("role");
					editor = words(p);
				}
			}
		}
	p.up();
}

words(p: ref Parser): string
{
	s := "";
	p.down();
	while((i := p.next()) != nil)
		pick t := i {
		Text =>	s += " " + t.ch;
		Tag =>	s += " " + words(p);
		}
	p.up();
	return squeeze(s);
}

heading()
{
	s := author;
	if(s != nil)
		s += ", ";
	s += title;
	if(editor != nil) {
		s += ", " + editor;
		if(role != nil)
			s += " (" + role + ")";
	}
	out.puts("# " + s + "\n");
	if(licence != nil)
		out.puts("# " + squeeze(licence) + "\n");
}

milestone(unit, n: string)
{
	d := 0;
	while(d < len n && n[d] >= '0' && n[d] <= '9')
		d++;
	if(d == 0)
		return;
	new := "";
	case unit {
	"section" =>
		if(d + 1 == len n && n[d] >= 'a' && n[d] <= 'e')
			new = n;
	"page" =>
		if(d + 1 == len n && (n[d] == 'a' || n[d] == 'b')) {
			page = n;
			new = n + "1";
		}
	"line" =>
		if(d == len n && page != nil)
			new = page + n;
	}
	if(new == nil || new == place)
		return;
	put();
	place = new;
}

put()
{
	s := squeeze(text);
	text = "";
	if(place == nil || s == nil)
		return;
	places++;
	out.puts(place + "\t" + s + "\n");
}

# one blank where there were any, and none at the ends
squeeze(s: string): string
{
	r := "";
	n := 0;
	for(i := 0; i < len s; i++) {
		c := s[i];
		if(c == ' ' || c == '\t' || c == '\n' || c == '\r')
			c = ' ';
		if(c == ' ' && (n == 0 || r[n-1] == ' '))
			continue;
		r[n++] = c;
	}
	if(n > 0 && r[n-1] == ' ')
		r = r[0:n-1];
	return r;
}

fatal(s: string)
{
	sys->fprint(sys->fildes(2), "phil/tei: %s\n", s);
	raise "fail:error";
}
